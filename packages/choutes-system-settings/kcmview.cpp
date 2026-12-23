/*
    SPDX-License-Identifier: GPL-3.0-or-later
*/
#include "kcmview.h"

#include <KCModule>
#include <KCModuleLoader>
#include <KPluginMetaData>
#include <KQuickConfigModule>
#include <KQuickConfigModuleLoader>
#include <QApplication>
#include <memory>
#include <QPainter>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QSGImageNode>
#include <QVBoxLayout>
#include <QWidget>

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
    m_tick.setInterval(250);
    connect(&m_tick, &QTimer::timeout, this, &KcmView::renderWidget);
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
    m_tick.stop();
    if (m_host) {
        qApp->removeEventFilter(this);
        delete m_host;
        m_image = QImage();
        m_imageChanged = true;
        setFlag(ItemHasContents, false);
        setAcceptedMouseButtons(Qt::NoButton);
        setAcceptHoverEvents(false);
    }
    if (m_quick) {
        // The pages belong to the module; take them out of the scene before it goes.
        for (int i = 0; i < m_quick->depth() - 1; ++i) {
            if (QQuickItem *page = m_quick->subPage(i))
                page->setParentItem(nullptr);
        }
        if (m_main)
            m_main->setParentItem(nullptr);
    }
    delete m_module;
    m_module = nullptr;
    m_quick = nullptr;
    m_main = nullptr;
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
        // As System Settings does it: the page first, then the values.
        m_main = m_quick->mainUi();
        if (!m_main) {
            m_error = m_quick->errorString().isEmpty() ? tr("This setting could not be opened.") : m_quick->errorString();
            delete m_quick;
            Q_EMIT stateChanged();
            return;
        }
        m_quick->load();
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
        m_host->setAttribute(Qt::WA_DontShowOnScreen);
        auto *layout = new QVBoxLayout(m_host);
        layout->setContentsMargins(0, 0, 0, 0);
        layout->addWidget(module->widget());
        module->load();
        setFlag(ItemHasContents, true);
        setAcceptedMouseButtons(Qt::AllButtons);
        setAcceptHoverEvents(true);
        setActiveFocusOnTab(true);
        qApp->installEventFilter(this);     // menus and dialogs of the module open over Settings
        placeWidget();
        m_tick.start();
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
        QQuickItem *page = i == 0 ? m_main.data() : m_quick->subPage(i - 1);
        if (!page)
            continue;
        page->setParentItem(this);
        page->setPosition(QPointF(0, 0));
        page->setSize(size());
        page->setVisible(i == current);
    }
    Q_EMIT pagesChanged();
}

void KcmView::placeWidget()
{
    if (!m_host)
        return;
    QQuickWindow *win = window();
    if (!win || width() < 1 || height() < 1)
        return;
    // Where the item is on the screen, so that menus of the module open under what was pressed.
    QRect rect = mapRectToScene(QRectF(0, 0, width(), height())).toAlignedRect();
    rect.translate(win->position());
    if (m_host->geometry() != rect) {
        m_host->setGeometry(rect);
        busy();
    }
    if (!m_host->isVisible()) {
        m_host->show();
        busy();
    }
}

void KcmView::busy()
{
    // Draw at once and often for a while after input; four times a second otherwise.
    m_lastInput.start();
    if (m_tick.interval() != 30)
        m_tick.setInterval(30);
    QTimer::singleShot(0, this, &KcmView::renderWidget);
}

void KcmView::renderWidget()
{
    if (!m_host || !window())
        return;
    if (m_lastInput.isValid() && m_lastInput.elapsed() > 1500 && m_tick.interval() != 250)
        m_tick.setInterval(250);
    const qreal dpr = window()->effectiveDevicePixelRatio();
    QImage image(m_host->size() * dpr, QImage::Format_ARGB32_Premultiplied);
    if (image.isNull())
        return;
    image.setDevicePixelRatio(dpr);
    image.fill(Qt::transparent);
    m_host->render(&image, QPoint(), QRegion(), QWidget::DrawWindowBackground | QWidget::DrawChildren);
    if (image == m_image)
        return;
    m_image = image;
    m_imageChanged = true;
    update();
}

QSGNode *KcmView::updatePaintNode(QSGNode *oldNode, UpdatePaintNodeData *)
{
    auto *node = static_cast<QSGImageNode *>(oldNode);
    if (m_image.isNull()) {
        delete node;
        return nullptr;
    }
    if (!node) {
        node = window()->createImageNode();
        node->setOwnsTexture(true);
        m_imageChanged = true;
    }
    if (m_imageChanged) {
        node->setTexture(window()->createTextureFromImage(m_image));
        m_imageChanged = false;
    }
    node->setRect(QRectF(QPointF(0, 0), QSizeF(m_image.size()) / m_image.devicePixelRatio()));
    return node;
}

bool KcmView::inHost(const QWidget *widget) const
{
    for (const QWidget *w = widget; w; w = w->parentWidget()) {
        if (w == m_host)
            return true;
    }
    return false;
}

bool KcmView::eventFilter(QObject *watched, QEvent *event)
{
    // A menu, list, tooltip or dialog of the module: a window of Settings, over Settings.
    if (m_host && event->type() == QEvent::Show && watched->isWidgetType()) {
        auto *widget = static_cast<QWidget *>(watched);
        if (widget != m_host && widget->isWindow() && inHost(widget->parentWidget())) {
            if (QWindow *handle = widget->windowHandle())
                handle->setTransientParent(window());
        }
    }
    if (m_host && (event->type() == QEvent::Hide || event->type() == QEvent::Show) && watched->isWidgetType()
        && inHost(static_cast<QWidget *>(watched)))
        busy();
    return QQuickItem::eventFilter(watched, event);
}

QWidget *KcmView::widgetAt(const QPointF &pos) const
{
    QWidget *child = m_host->childAt(pos.toPoint());
    return child ? child : m_host.data();
}

void KcmView::sendMouse(QEvent::Type type, QMouseEvent *event, QWidget *target)
{
    if (!target)
        return;
    const QPointF local = target->mapFrom(m_host, event->position().toPoint());
    const QPointF global = m_host->mapToGlobal(event->position().toPoint());
    QMouseEvent copy(type, local, event->position(), global, event->button(), event->buttons(), event->modifiers(),
                     event->pointingDevice());
    QApplication::sendEvent(target, &copy);
}

void KcmView::setUnderMouse(QWidget *widget, const QPointF &pos)
{
    if (widget == m_under)
        return;
    QList<QWidget *> leaving, entering;
    for (QWidget *w = m_under; w && w != m_host->parentWidget(); w = w->parentWidget())
        leaving << w;
    for (QWidget *w = widget; w && w != m_host->parentWidget(); w = w->parentWidget())
        entering.prepend(w);
    for (QWidget *w : std::as_const(leaving)) {
        if (entering.contains(w))
            continue;
        w->setAttribute(Qt::WA_UnderMouse, false);
        QEvent leave(QEvent::Leave);
        QApplication::sendEvent(w, &leave);
        if (w->testAttribute(Qt::WA_Hover)) {
            QHoverEvent hover(QEvent::HoverLeave, QPointF(-1, -1), QPointF(-1, -1), w->mapFrom(m_host, pos.toPoint()));
            QApplication::sendEvent(w, &hover);
        }
        w->update();
    }
    for (QWidget *w : std::as_const(entering)) {
        if (leaving.contains(w))
            continue;
        w->setAttribute(Qt::WA_UnderMouse, true);
        const QPointF local = w->mapFrom(m_host, pos.toPoint());
        QEnterEvent enter(local, pos, m_host->mapToGlobal(pos.toPoint()));
        QApplication::sendEvent(w, &enter);
        if (w->testAttribute(Qt::WA_Hover)) {
            QHoverEvent hover(QEvent::HoverEnter, local, m_host->mapToGlobal(pos.toPoint()), QPointF(-1, -1));
            QApplication::sendEvent(w, &hover);
        }
        w->update();
    }
    m_under = widget;
#if QT_CONFIG(cursor)
    setCursor(widget ? widget->cursor() : QCursor());
#endif
}

void KcmView::mousePressEvent(QMouseEvent *event)
{
    if (!m_host)
        return QQuickItem::mousePressEvent(event);
    forceActiveFocus(Qt::MouseFocusReason);
    m_grab = widgetAt(event->position());
    setUnderMouse(m_grab, event->position());
    sendMouse(QEvent::MouseButtonPress, event, m_grab);
    event->accept();
    busy();
}

void KcmView::mouseMoveEvent(QMouseEvent *event)
{
    if (!m_host)
        return QQuickItem::mouseMoveEvent(event);
    QWidget *target = m_grab ? m_grab.data() : widgetAt(event->position());
    sendMouse(QEvent::MouseMove, event, target);
    event->accept();
    busy();
}

void KcmView::mouseReleaseEvent(QMouseEvent *event)
{
    if (!m_host)
        return QQuickItem::mouseReleaseEvent(event);
    QWidget *target = m_grab ? m_grab.data() : widgetAt(event->position());
    m_grab = nullptr;
    sendMouse(QEvent::MouseButtonRelease, event, target);
    setUnderMouse(widgetAt(event->position()), event->position());
    event->accept();
    busy();
}

void KcmView::mouseDoubleClickEvent(QMouseEvent *event)
{
    if (!m_host)
        return QQuickItem::mouseDoubleClickEvent(event);
    m_grab = widgetAt(event->position());
    sendMouse(QEvent::MouseButtonDblClick, event, m_grab);
    event->accept();
    busy();
}

void KcmView::hoverMoveEvent(QHoverEvent *event)
{
    if (!m_host)
        return QQuickItem::hoverMoveEvent(event);
    QWidget *target = widgetAt(event->position());
    setUnderMouse(target, event->position());
    QMouseEvent move(QEvent::MouseMove, target->mapFrom(m_host, event->position().toPoint()), event->position(),
                     m_host->mapToGlobal(event->position().toPoint()), Qt::NoButton, Qt::NoButton, event->modifiers());
    QApplication::sendEvent(target, &move);
    busy();
}

void KcmView::hoverLeaveEvent(QHoverEvent *event)
{
    if (m_host) {
        setUnderMouse(nullptr, event->position());
        busy();
    }
    QQuickItem::hoverLeaveEvent(event);
}

void KcmView::wheelEvent(QWheelEvent *event)
{
    if (!m_host)
        return QQuickItem::wheelEvent(event);
    QWidget *target = widgetAt(event->position());
    QWheelEvent copy(target->mapFrom(m_host, event->position().toPoint()), m_host->mapToGlobal(event->position().toPoint()),
                     event->pixelDelta(), event->angleDelta(), event->buttons(), event->modifiers(), event->phase(),
                     event->inverted(), Qt::MouseEventNotSynthesized, event->pointingDevice());
    QApplication::sendEvent(target, &copy);
    event->accept();
    busy();
}

void KcmView::keyPressEvent(QKeyEvent *event)
{
    if (!m_host)
        return QQuickItem::keyPressEvent(event);
    QWidget *target = m_host->focusWidget() ? m_host->focusWidget() : m_host.data();
    std::unique_ptr<QKeyEvent> copy(event->clone());
    QApplication::sendEvent(target, copy.get());
    event->accept();     // Tab and the arrows stay inside the module
    busy();
}

void KcmView::keyReleaseEvent(QKeyEvent *event)
{
    if (!m_host)
        return QQuickItem::keyReleaseEvent(event);
    QWidget *target = m_host->focusWidget() ? m_host->focusWidget() : m_host.data();
    std::unique_ptr<QKeyEvent> copy(event->clone());
    QApplication::sendEvent(target, copy.get());
    event->accept();
    busy();
}

void KcmView::focusInEvent(QFocusEvent *event)
{
    QQuickItem::focusInEvent(event);
    if (!m_host)
        return;
    // shortcut: no input method (compose, Asian input) for the QtWidgets modules; they take plain keys.
    QT_WARNING_PUSH
    QT_WARNING_DISABLE_DEPRECATED
    QApplication::setActiveWindow(m_host);   // text fields show their cursor
    QT_WARNING_POP
    if (!m_host->focusWidget())
        m_host->nextInFocusChain()->setFocus(Qt::TabFocusReason);
    busy();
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
    // Page 0 is the main page; the pushed pages are subPage(0) and on.
    if (!m_quick || m_quick->currentIndex() < 1 || m_quick->currentIndex() > m_quick->depth() - 1)
        return QString();
    QQuickItem *page = m_quick->subPage(m_quick->currentIndex() - 1);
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
