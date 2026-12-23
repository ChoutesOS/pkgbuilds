/*
    SPDX-License-Identifier: GPL-3.0-or-later
*/
#include "kcmview.h"

#include <KCModule>
#include <KCModuleLoader>
#include <KPluginMetaData>
#include <KQuickConfigModule>
#include <KQuickConfigModuleLoader>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QVBoxLayout>
#include <QWidget>
#include <QWindow>

// The folders that System Settings and Info Center load their modules from.
static const QStringList folders = {
    QStringLiteral("plasma/kcms/systemsettings"),
    QStringLiteral("plasma/kcms/systemsettings_qwidgets"),
    QStringLiteral("plasma/kcms/kinfocenter"),
    QStringLiteral("plasma/kcms/desktop"),
};

static KPluginMetaData findModule(const QString &name, bool *widgets)
{
    for (const QString &folder : folders) {
        const KPluginMetaData data = KPluginMetaData::findPluginById(folder, name);
        if (data.isValid()) {
            *widgets = folder.endsWith(QLatin1String("_qwidgets"));
            return data;
        }
    }
    return {};
}

KcmView::KcmView(QQuickItem *parent)
    : QQuickItem(parent)
{
    setFlag(ItemHasContents, false);
}

KcmView::~KcmView()
{
    unload();
}

bool KcmView::installed(const QString &name)
{
    bool widgets = false;
    return findModule(name, &widgets).isValid();
}

void KcmView::setName(const QString &name)
{
    if (name == m_name)
        return;
    m_name = name;
    Q_EMIT nameChanged();
    if (isComponentComplete())
        load();
}

void KcmView::setArgs(const QStringList &args)
{
    if (args == m_args)
        return;
    m_args = args;
    Q_EMIT argsChanged();
}

void KcmView::componentComplete()
{
    QQuickItem::componentComplete();
    load();
}

void KcmView::unload()
{
    if (m_frame)
        disconnect(m_frame);
    if (m_host) {
        if (QWindow *handle = m_host->windowHandle())
            handle->setParent(nullptr);
        delete m_host;
    }
    if (m_quick) {
        // The pages belong to the module; take them out of the scene before it goes.
        for (int i = 0; i < m_quick->depth(); ++i) {
            if (QQuickItem *page = m_quick->subPage(i))
                page->setParentItem(nullptr);
        }
    }
    delete m_module;
    m_module = nullptr;
    m_quick = nullptr;
}

void KcmView::load()
{
    unload();
    m_error.clear();
    m_title.clear();
    if (m_name.isEmpty()) {
        Q_EMIT stateChanged();
        return;
    }
    bool widgets = false;
    const KPluginMetaData data = findModule(m_name, &widgets);
    if (!data.isValid()) {
        m_error = tr("This setting is not installed.");
        Q_EMIT stateChanged();
        return;
    }
    m_title = data.name();
    QVariantList args;
    for (const QString &arg : std::as_const(m_args))
        args << arg;

    if (!widgets) {
        QQmlEngine *engine = qmlEngine(this);
        // The engine of Settings; it is not ours to delete.
        const std::shared_ptr<QQmlEngine> shared(engine, [](QQmlEngine *) { });
        auto result = KQuickConfigModuleLoader::loadModule(data, this, args, shared);
        if (!result) {
            m_error = result.errorText.isEmpty() ? tr("This setting could not be opened.") : result.errorText;
            Q_EMIT stateChanged();
            return;
        }
        m_quick = result.plugin;
        m_module = m_quick;
        m_quick->load();
        if (!m_quick->mainUi()) {
            m_error = m_quick->errorString().isEmpty() ? tr("This setting could not be opened.") : m_quick->errorString();
            delete m_quick;
            Q_EMIT stateChanged();
            return;
        }
        connect(m_quick, &KQuickConfigModule::pagePushed, this, [this] {
            m_quick->setCurrentIndex(m_quick->depth() - 1);
            showPages();
        });
        connect(m_quick, &KQuickConfigModule::pageRemoved, this, &KcmView::showPages);
        connect(m_quick, &KQuickConfigModule::currentIndexChanged, this, &KcmView::showPages);
        connect(m_quick, &KQuickConfigModule::depthChanged, this, &KcmView::showPages);
        showPages();
    } else {
        KCModule *module = KCModuleLoader::loadModule(data, nullptr, args);
        if (!module) {
            m_error = tr("This setting could not be opened.");
            Q_EMIT stateChanged();
            return;
        }
        m_module = module;
        m_host = new QWidget;
        m_host->setObjectName(QStringLiteral("kcmWidgetHost"));
        m_host->setWindowFlag(Qt::FramelessWindowHint);
        m_host->setAttribute(Qt::WA_NativeWindow);
        auto *layout = new QVBoxLayout(m_host);
        layout->setContentsMargins(0, 0, 0, 0);
        layout->addWidget(module->widget());
        module->load();
        m_host->winId();
        placeWidget();
    }
    connect(m_module, &KAbstractConfigModule::needsSaveChanged, this, &KcmView::moduleChanged);
    connect(m_module, &KAbstractConfigModule::representsDefaultsChanged, this, &KcmView::moduleChanged);
    connect(m_module, &KAbstractConfigModule::buttonsChanged, this, &KcmView::moduleChanged);
    Q_EMIT stateChanged();
    Q_EMIT moduleChanged();
}

void KcmView::showPages()
{
    if (!m_quick)
        return;
    const int count = m_quick->depth();
    const int current = qBound(0, m_quick->currentIndex(), qMax(0, count - 1));
    for (int i = 0; i < count; ++i) {
        QQuickItem *page = i == 0 ? m_quick->mainUi() : m_quick->subPage(i);
        if (!page)
            continue;
        page->setParentItem(this);
        page->setPosition(QPointF(0, 0));
        page->setSize(size());
        page->setVisible(i == current);
    }
    if (count == 0) {
        if (QQuickItem *page = m_quick->mainUi()) {
            page->setParentItem(this);
            page->setPosition(QPointF(0, 0));
            page->setSize(size());
            page->setVisible(true);
        }
    }
    Q_EMIT pagesChanged();
}

void KcmView::placeWidget()
{
    if (!m_host)
        return;
    QQuickWindow *win = window();
    if (!win || !isVisible() || width() < 1 || height() < 1) {
        m_host->hide();
        return;
    }
    QWindow *handle = m_host->windowHandle();
    if (handle && handle->parent() != win)
        handle->setParent(win);
    const QRect rect = mapRectToScene(QRectF(0, 0, width(), height())).toAlignedRect();
    if (m_host->geometry() != rect)
        m_host->setGeometry(rect);
    if (!m_host->isVisible())
        m_host->show();
}

void KcmView::geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry)
{
    QQuickItem::geometryChange(newGeometry, oldGeometry);
    if (m_quick)
        showPages();
    placeWidget();
}

void KcmView::itemChange(ItemChange change, const ItemChangeData &value)
{
    QQuickItem::itemChange(change, value);
    if (change == ItemSceneChange) {
        if (m_frame)
            disconnect(m_frame);
        // The page slides in and the window resizes: the child window follows every frame.
        if (value.window)
            m_frame = connect(value.window, &QQuickWindow::afterAnimating, this, &KcmView::placeWidget);
        placeWidget();
    } else if (change == ItemVisibleHasChanged) {
        placeWidget();
    }
}

bool KcmView::needsSave() const
{
    return m_module && m_module->needsSave();
}

bool KcmView::representsDefaults() const
{
    return m_module && m_module->representsDefaults();
}

bool KcmView::hasApply() const
{
    return m_module && (m_module->buttons() & KAbstractConfigModule::Apply);
}

bool KcmView::hasDefaults() const
{
    return m_module && (m_module->buttons() & KAbstractConfigModule::Default);
}

int KcmView::depth() const
{
    return m_quick ? qMax(1, m_quick->currentIndex() + 1) : 1;
}

QString KcmView::pageTitle() const
{
    if (!m_quick || m_quick->currentIndex() < 1)
        return QString();
    QQuickItem *page = m_quick->subPage(m_quick->currentIndex());
    return page ? page->property("title").toString() : QString();
}

void KcmView::apply()
{
    if (m_module)
        m_module->save();
}

void KcmView::reset()
{
    if (m_module)
        m_module->load();
}

void KcmView::defaults()
{
    if (m_module)
        m_module->defaults();
}

void KcmView::back()
{
    if (!m_quick || m_quick->depth() < 2)
        return;
    m_quick->pop();
    m_quick->setCurrentIndex(m_quick->depth() - 1);
    showPages();
}
