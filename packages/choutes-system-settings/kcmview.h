/*
    KcmView: a KDE settings module (KCM) shown inside the window of Settings, in place of a
    window of its own (kcmshell6). QML modules become part of the page. The few QtWidgets modules
    are drawn into the page from a widget that is never shown on screen, and get the mouse and
    keyboard input of the item (Wayland has no child windows for them).
    SPDX-License-Identifier: GPL-3.0-or-later
*/
#pragma once

#include <QElapsedTimer>
#include <QImage>
#include <QPointer>
#include <QQuickItem>
#include <QTimer>
#include <QtQml/qqmlregistration.h>
#include <QWidget>
#include <KAbstractConfigModule>
#include <KQuickConfigModule>


class KcmView : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString name READ name WRITE setName NOTIFY nameChanged)
    Q_PROPERTY(QStringList args READ args WRITE setArgs NOTIFY argsChanged)
    Q_PROPERTY(bool ready READ ready NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)
    Q_PROPERTY(QString title READ title NOTIFY stateChanged)
    Q_PROPERTY(bool widgets READ widgets NOTIFY stateChanged)
    Q_PROPERTY(bool needsSave READ needsSave NOTIFY moduleChanged)
    Q_PROPERTY(bool representsDefaults READ representsDefaults NOTIFY moduleChanged)
    Q_PROPERTY(bool hasApply READ hasApply NOTIFY moduleChanged)
    Q_PROPERTY(bool hasDefaults READ hasDefaults NOTIFY moduleChanged)
    Q_PROPERTY(int depth READ depth NOTIFY pagesChanged)
    Q_PROPERTY(QString pageTitle READ pageTitle NOTIFY pagesChanged)

public:
    explicit KcmView(QQuickItem *parent = nullptr);
    ~KcmView() override;

    QString name() const { return m_name; }
    void setName(const QString &name);
    QStringList args() const { return m_args; }
    void setArgs(const QStringList &args);
    bool ready() const { return m_module; }
    QString error() const { return m_error; }
    QString title() const { return m_title; }
    bool widgets() const { return m_host; }
    bool needsSave() const;
    bool representsDefaults() const;
    bool hasApply() const;
    bool hasDefaults() const;
    int depth() const;
    QString pageTitle() const;

    // Whether a module of this name is installed (one of the folders of System Settings and Info Center).
    Q_INVOKABLE static bool installed(const QString &name);

    Q_INVOKABLE void apply();
    Q_INVOKABLE void reset();
    Q_INVOKABLE void defaults();
    Q_INVOKABLE void back();

Q_SIGNALS:
    void nameChanged();
    void argsChanged();
    void stateChanged();
    void moduleChanged();
    void pagesChanged();

protected:
    void componentComplete() override;
    void geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry) override;
    void itemChange(ItemChange change, const ItemChangeData &value) override;
    QSGNode *updatePaintNode(QSGNode *node, UpdatePaintNodeData *data) override;
    bool eventFilter(QObject *watched, QEvent *event) override;
    void mousePressEvent(QMouseEvent *event) override;
    void mouseMoveEvent(QMouseEvent *event) override;
    void mouseReleaseEvent(QMouseEvent *event) override;
    void mouseDoubleClickEvent(QMouseEvent *event) override;
    void hoverMoveEvent(QHoverEvent *event) override;
    void hoverLeaveEvent(QHoverEvent *event) override;
    void wheelEvent(QWheelEvent *event) override;
    void keyPressEvent(QKeyEvent *event) override;
    void keyReleaseEvent(QKeyEvent *event) override;
    void focusInEvent(QFocusEvent *event) override;

private:
    void load();
    void unload();
    void showPages();
    void placeWidget();
    void renderWidget();
    void busy();
    QWidget *widgetAt(const QPointF &pos) const;
    void sendMouse(QEvent::Type type, QMouseEvent *event, QWidget *target);
    void setUnderMouse(QWidget *widget, const QPointF &pos);
    bool inHost(const QWidget *widget) const;

    QString m_name;
    QStringList m_args;
    QString m_error;
    QString m_title;
    QPointer<KAbstractConfigModule> m_module;
    QPointer<KQuickConfigModule> m_quick;
    QPointer<QQuickItem> m_main;
    QPointer<QWidget> m_host;
    QPointer<QWidget> m_grab;
    QPointer<QWidget> m_under;
    QImage m_image;
    bool m_imageChanged = false;
    QTimer m_tick;
    QElapsedTimer m_lastInput;
    QMetaObject::Connection m_frame;
};
