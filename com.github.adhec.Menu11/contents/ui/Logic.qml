import QtQuick
import org.kde.plasma.plasma5support as Plasma5Support

Item {
    // Команды: в Plasma 6 у «executable» нет нативного QML-эквивалента
    // (ProcessRunner из org.kde.plasma.private.kicker наружу даёт только
    // runMenuEditor), поэтому исполняемые команды — Plasma5Support.DataSource.
    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: function(source, data) {
            disconnectSource(source)
        }
    }

    function openUrl(url) {
        if (url.toString().endsWith(".desktop")) {
            // кавычки: url идёт через шелл, пути с пробелами иначе разваливаются
            executable.connectSource("kioclient exec '" + url + "'")
        } else {
            // нативный путь Plasma 6/Qt: без шелла, без проблем с пробелами
            // и кавычками в путях
            Qt.openUrlExternally(url)
        }
    }
    
    function runCommand(cmd) {
        executable.connectSource(cmd)
    }
}
