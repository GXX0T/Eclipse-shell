// M3/M3SubPageContainer.qml
import QtQuick
import ".."
import "../config"

Item {
    id: container

    property string currentPage: "main"
    property string rootPage: "main"
    property string headerTitle: ""
    property bool showHeader: currentPage !== rootPage
    property bool hideBackButton: false
    property bool headerBlocked: false
    property real slideDistance: Properties.m3SubPageSlideDistance

    signal backRequested()

    property string _lastPage: currentPage
    property real _offsetX: 0.0
    property real _contentOpacity: 1.0

    default property alias contentData: innerCol.data

    width: parent ? parent.width : 500
    implicitHeight: innerCol.implicitHeight
    height: implicitHeight
    property int spacing: Properties.sys.grid.lg

    function resetImmediate(page) {
        transitionAnim.stop();
        _lastPage = page;
        _offsetX = 0.0;
        _contentOpacity = 1.0;
    }

    onCurrentPageChanged: {
        if (currentPage === _lastPage) return;
        const goingForward = (currentPage !== rootPage);
        _lastPage = currentPage;

        transitionAnim.stop();
        _offsetX = goingForward ? slideDistance : -slideDistance;
        _contentOpacity = 0.0;
        transitionAnim.restart();
    }

    ParallelAnimation {
        id: transitionAnim
        NumberAnimation {
            target: container
            property: "_offsetX"
            to: 0.0
            duration: Animations.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveDefaultSpatialCurve
        }
        NumberAnimation {
            target: container
            property: "_contentOpacity"
            to: 1.0
            duration: Animations.expressiveFastEffectsDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.expressiveFastEffectsCurve
        }
    }

    Column {
        id: innerCol
        width: container.width
        spacing: container.spacing
        opacity: container._contentOpacity
        transform: Translate { x: container._offsetX }

        M3SubPageHeader {
            visible: container.showHeader
            width: parent.width
            title: container.headerTitle
            hideBackButton: container.hideBackButton
            blocked: container.headerBlocked
            onBackClicked: container.backRequested()
        }
    }
}
