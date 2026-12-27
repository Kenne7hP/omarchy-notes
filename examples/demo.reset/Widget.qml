import QtQuick
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "demo.reset"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  property bool hasNews: false

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    active: root.hasNews
    text: strings.t(root.hasNews ? "news" : "idle")
    tooltipText: strings.t("hint")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.hasNews = !root.hasNews
      if (mouseButton === Qt.RightButton) root.hasNews = false
    }
  }
}
