import QtQuick
import QtQuick.Layouts
import Qt.labs.platform as Platform
import Qt.labs.folderlistmodel
import org.kde.plasma.plasmoid
import org.kde.plasma.components 3.0 as PlasmaComponents
import org.kde.kirigami 2.20 as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation

    // ── Theme ──────────────────────────────────────────────────────────────
    // Gu7i-Selva (telemetría), los mismos valores que kde-notifications y
    // kde-controlcenter. En oscuro el fondo es transparente: el marco del popup
    // (carbón con corchetes naranjas) lo pone el tema de Plasma. En claro se
    // pinta un fondo propio, porque ese marco es siempre oscuro.
    // "auto" mira el esquema de Plasma; light/dark lo fijan (Plasmoid.configuration.theme).
    //
    // Naranja = acción o selección. Verde = está corriendo. Rojo = destructivo.
    readonly property bool dark: {
        var mode = Plasmoid.configuration.theme
        if (mode === "dark")  return true
        if (mode === "light") return false
        return Kirigami.Theme.backgroundColor.hslLightness < 0.5
    }
    readonly property QtObject pal: QtObject {
        readonly property color body:     root.dark ? "transparent" : "#edeae0"
        readonly property color text:     root.dark ? "#edeae0" : "#161a1e"
        readonly property color muted:    root.dark ? "#aeafb9" : "#565a60"
        readonly property color accent:   "#ff4f00"
        readonly property color ink:      "#161a1e"
        readonly property color hover:    root.dark ? "#2a3037" : "#dedacd"
        readonly property color line:     root.dark ? "#343a41" : "#bdb9ab"
        readonly property color edge:     root.dark ? "#565e68" : "#8f8b7e"   // borde de lo que se puede pulsar
        readonly property color positive: root.dark ? "#35d07f" : "#0b7a42"
        readonly property color negative: root.dark ? "#e05468" : "#b3263c"
        readonly property color footer:   root.dark ? "#101316" : "#dedacd"
        readonly property string mono: "JetBrains Mono"
        readonly property string cond: "Barlow Condensed"
        readonly property string sans: "Barlow"
    }

    component Mono: Text {
        textFormat: Text.PlainText
        font { family: root.pal.mono; pixelSize: 11 }
        color: root.pal.muted
        elide: Text.ElideRight
    }

    // ── DataSource ─────────────────────────────────────────────────────────
    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName) => disconnectSource(sourceName)
        function exec(cmd) { connectSource(cmd) }
    }

    property var editorOptions: {
        var list = Plasmoid.configuration.editorsList
        if (!list || list.length === 0) return [
            { name: "VS Code", cmd: "code --new-window", icon: "code" },
            { name: "Kate",    cmd: "kate",               icon: "kate" },
            { name: "Vim",     cmd: "konsole -e vim",     icon: "utilities-terminal" }
        ]
        return list.map(function(e) {
            var p = e.split("|")
            return { name: p[0] || "", cmd: p[1] || "", icon: p[2] || "document-edit" }
        })
    }

    function openProject(projectPath, editorCmd) {
        executable.exec((editorCmd || "code --new-window") + " '" + projectPath + "'")
    }
    function projectName(path) {
        return path.split("/").filter(s => s.length > 0).pop() || path
    }
    function addProject(path) {
        var list = Plasmoid.configuration.projects.slice()
        if (list.indexOf(path) < 0) {
            list.push(path)
            Plasmoid.configuration.projects = list
            var editors = Plasmoid.configuration.projectEditors.slice()
            editors.push("code --new-window")
            Plasmoid.configuration.projectEditors = editors
        }
    }
    function removeProject(idx) {
        var list = Plasmoid.configuration.projects.slice()
        list.splice(idx, 1)
        Plasmoid.configuration.projects = list
        var editors = Plasmoid.configuration.projectEditors.slice()
        editors.splice(idx, 1)
        Plasmoid.configuration.projectEditors = editors
    }
    function moveProject(from, to) {
        if (from === to) return
        var projects = Plasmoid.configuration.projects.slice()
        var editors  = Plasmoid.configuration.projectEditors.slice()
        var p = projects.splice(from, 1)[0]
        var e = editors.splice(from, 1)[0]
        projects.splice(to, 0, p)
        editors.splice(to, 0, e)
        Plasmoid.configuration.projects       = projects
        Plasmoid.configuration.projectEditors = editors
    }
    function extractFirstPort(portsStr) {
        if (!portsStr || portsStr.length === 0) return ""
        var seen = {}, ports = [], re = /:(\d+)->/g, m
        while ((m = re.exec(portsStr)) !== null) {
            if (!seen[m[1]]) { seen[m[1]] = true; ports.push(m[1]) }
        }
        return ports.join(" · ")
    }

    Platform.FolderDialog {
        id: folderDialog
        title: "Seleccionar carpeta del proyecto"
        folder: "file:///home/guti/Code"
        onAccepted: addProject(folder.toString().replace("file://", ""))
    }

    // ── Compact ────────────────────────────────────────────────────────────
    compactRepresentation: MouseArea {
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
        Accessible.role: Accessible.Button
        Accessible.name: "Proyectos"
        Accessible.onPressAction: root.expanded = !root.expanded
        // "</>" en el estilo de línea Gu7i-Selva (contents/icons/codeprojects.svg).
        Kirigami.Icon {
            anchors.centerIn: parent
            source: Qt.resolvedUrl("../icons/codeprojects.svg")
            isMask: true
            color: Kirigami.Theme.textColor
            // Gu7i-Selva: todos los glifos del panel superior comparten caja
            // (0.62 del alto del panel, como las mayúsculas del reloj) y tamaño exacto, sin redondear a 16/22.
            width: Math.round(Math.min(parent.width, parent.height) * 0.62)
            height: width
            roundToIconSize: false
            opacity: parent.containsMouse ? 0.7 : 1.0
            Behavior on opacity { NumberAnimation { duration: 100 } }
        }
    }

    // ── Full representation ────────────────────────────────────────────────
    fullRepresentation: Rectangle {
        id: fullRep
        color: root.pal.body

        Layout.minimumWidth:   Kirigami.Units.gridUnit * 28
        Layout.preferredWidth: Kirigami.Units.gridUnit * 30
        Layout.minimumHeight:  Kirigami.Units.gridUnit * 18
        Layout.preferredHeight: Kirigami.Units.gridUnit * 36

        property string searchText: ""
        property bool   searchVisible:         false
        property bool   dragEnabled:           false
        property bool   deleteEnabled:         false
        property bool   editorSelectorEnabled: false
        property int    draggedIndex:    -1
        property int    dropTargetIndex: -1

        onDragEnabledChanged: {
            if (!dragEnabled) { draggedIndex = -1; dropTargetIndex = -1 }
        }

        property var filteredProjects: {
            var q = searchText.toLowerCase()
            var projects = Plasmoid.configuration.projects
            var result = []
            for (var i = 0; i < projects.length; i++) {
                var name = root.projectName(projects[i]).toLowerCase()
                if (q === "" || name.indexOf(q) >= 0)
                    result.push({ path: projects[i], origIndex: i })
            }
            return result
        }

        // Shared running-state map: origIndex → bool. Each project card writes here.
        property var projectRunningStates: ({})

        function setProjectRunning(idx, val) {
            var s = Object.assign({}, projectRunningStates)  // new object → QML detects change
            s[idx] = val
            projectRunningStates = s
        }

        property int runningCount: {
            var n = 0
            var keys = Object.keys(projectRunningStates)
            for (var i = 0; i < keys.length; i++) if (projectRunningStates[keys[i]]) n++
            return n
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // ── HEADER ──────────────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 14; Layout.rightMargin: 14; Layout.topMargin: 8; Layout.bottomMargin: 8
                spacing: 8
                Text {
                    Layout.fillWidth: true
                    textFormat: Text.StyledText
                    text: "PROYECTOS <font color='" + root.pal.accent + "'>//</font> " + Plasmoid.configuration.projects.length
                    font { family: root.pal.cond; pixelSize: 24; weight: Font.ExtraBold; letterSpacing: 0.5 }
                    color: root.pal.text
                }
                Btn {
                    pal: root.pal; primary: true; icon: "plus"; text: "Añadir"
                    tip: "Añadir proyecto"
                    onClicked: folderDialog.open()
                }
            }

            // ── TOOLBAR ─────────────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 14; Layout.rightMargin: 14; Layout.bottomMargin: 10
                spacing: 4
                uniformCellSizes: true
                Repeater {
                    model: [
                        { icon: "search", label: "Buscar", tip: "Buscar proyecto",    prop: "searchVisible" },
                        { icon: "move",   label: "Mover",  tip: "Reordenar",          prop: "dragEnabled" },
                        { icon: "edit",   label: "Editor", tip: "Selector de editor", prop: "editorSelectorEnabled" },
                        { icon: "trash",  label: "Quitar", tip: "Quitar proyectos",   prop: "deleteEnabled" }
                    ]
                    Btn {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 30
                        pal: root.pal
                        icon: modelData.icon; text: modelData.label; tip: modelData.tip
                        on: fullRep[modelData.prop]
                        onClicked: {
                            var newVal = !fullRep[modelData.prop]
                            fullRep[modelData.prop] = newVal
                            if (modelData.prop === "searchVisible") {
                                if (newVal) searchField.forceActiveFocus()
                                else searchField.text = ""
                            }
                        }
                    }
                }
            }

            // ── SEARCH FIELD ─────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 14; Layout.rightMargin: 14; Layout.bottomMargin: 10
                implicitHeight: 30
                visible: fullRep.searchVisible
                color: root.pal.footer
                border.width: 1
                border.color: searchField.activeFocus ? root.pal.accent : root.pal.edge

                RowLayout {
                    anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
                    spacing: 8
                    Glyph { name: "search"; implicitWidth: 12; implicitHeight: 12; color: root.pal.muted }
                    TextInput {
                        id: searchField
                        Layout.fillWidth: true
                        clip: true
                        font { family: root.pal.mono; pixelSize: 12 }
                        color: root.pal.text
                        selectionColor: root.pal.accent
                        selectedTextColor: root.pal.ink
                        onTextChanged: fullRep.searchText = text
                        Keys.onEscapePressed: {
                            fullRep.searchVisible = false
                            text = ""
                        }
                    }
                    Mono { text: "ESC"; font.pixelSize: 10 }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.pal.line }

            // ── EMPTY STATES ─────────────────────────────────────────────────
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                visible: fullRep.filteredProjects.length === 0
                readonly property bool none: Plasmoid.configuration.projects.length === 0
                Column {
                    anchors.centerIn: parent; spacing: 8
                    Glyph {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: parent.parent.none ? "box" : "search"
                        width: 28; height: 28; color: root.pal.muted
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.parent.none ? "SIN PROYECTOS" : "SIN RESULTADOS"
                        font { family: root.pal.cond; pixelSize: 20; bold: true; letterSpacing: 0.3 }
                        color: root.pal.text
                    }
                    Mono {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: parent.parent.none
                        text: "Usa Añadir para elegir una carpeta"
                    }
                }
            }

            // ── PROJECT LIST ─────────────────────────────────────────────────
            PlasmaComponents.ScrollView {
                id: projectsScrollView
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                visible: fullRep.filteredProjects.length > 0

                Column {
                    width: projectsScrollView.availableWidth
                    spacing: 8
                    topPadding: 10; bottomPadding: 10

                    Repeater {
                        id: projectsRepeater
                        model: fullRep.filteredProjects

                        delegate: Column {
                            id: projectItem
                            width: parent ? parent.width - 28 : 0
                            x: 14

                            property string projectPath: modelData.path
                            property int    origIndex:   modelData.origIndex

                            property bool isRunning:  false
                            property bool isLoading:  false
                            property bool isStarting: false
                            property bool isExpanded: false
                            property var  containerList: []

                            readonly property bool live: isRunning || isStarting

                            // Puertos publicados, sin repetir, para la fila de meta.
                            readonly property var portsList: {
                                var seen = {}, out = []
                                for (var i = 0; i < containerList.length; i++) {
                                    var re = /:(\d+)->/g, m, s = containerList[i].ports || ""
                                    while ((m = re.exec(s)) !== null)
                                        if (!seen[m[1]]) { seen[m[1]] = true; out.push(":" + m[1]) }
                                }
                                return out
                            }
                            // Seis puertos en fila son ruido: se enseñan tres y el resto
                            // se cuenta. La lista completa va en el tooltip.
                            readonly property string portsLabel: {
                                if (portsList.length <= 3) return portsList.join("  ")
                                return portsList.slice(0, 3).join("  ") + "  +" + (portsList.length - 3)
                            }

                            onIsRunningChanged:  fullRep.setProjectRunning(origIndex, isRunning || isStarting)
                            onIsStartingChanged: fullRep.setProjectRunning(origIndex, isRunning || isStarting)

                            property var composeFilePaths:     []
                            property var composeFileNames:     []
                            property int selectedComposeIndex: 0
                            property var composeProfiles:      []
                            property int selectedProfileIndex: -1

                            property string currentEditor: {
                                var editors = Plasmoid.configuration.projectEditors
                                return (editors && editors.length > origIndex) ? editors[origIndex] : "code --new-window"
                            }

                            function setEditor(cmd) {
                                var editors = Plasmoid.configuration.projectEditors.slice()
                                while (editors.length <= origIndex) editors.push("code --new-window")
                                editors[origIndex] = cmd
                                Plasmoid.configuration.projectEditors = editors
                            }
                            function dockerComposeBase(allProfiles) {
                                var base = composeFilePaths.length > 0
                                    ? "docker compose -f '" + composeFilePaths[selectedComposeIndex] + "'"
                                    : "docker compose --project-directory '" + projectPath + "'"
                                // Servicios como el ngrok de jomely viven detrás de un
                                // profile y no arrancan con un `up -d` a secas; sin el
                                // flag, quedan invisibles para todo el widget.
                                if (allProfiles)
                                    // STOP debe bajar todo, sin importar qué profile esté
                                    // seleccionado — si no, un servicio con profile queda
                                    // corriendo huérfano tras cerrar el proyecto.
                                    base += " --profile '*'"
                                else if (selectedProfileIndex >= 0 && selectedProfileIndex < composeProfiles.length)
                                    base += " --profile '" + composeProfiles[selectedProfileIndex] + "'"
                                return base
                            }

                            // ── Data sources ──────────────────────────────────
                            FolderListModel {
                                id: dockerFiles
                                folder: "file://" + projectPath
                                showFiles: true; showDirs: false
                                nameFilters: ["docker-compose*.yml","docker-compose*.yaml","compose*.yml","compose*.yaml"]
                                onCountChanged: {
                                    if (count === 0) return
                                    var names = [], paths = []
                                    for (var i = 0; i < count; i++) {
                                        names.push(dockerFiles.get(i, "fileName"))
                                        paths.push(dockerFiles.get(i, "filePath"))
                                    }
                                    // Orden alfabético pondría docker-compose.dev.yml antes
                                    // que docker-compose.yml; el archivo base es el que se
                                    // quiere casi siempre, así que va por default.
                                    var preferred = ["docker-compose.yml","docker-compose.yaml","compose.yml","compose.yaml"]
                                    var defIndex = 0
                                    for (var p = 0; p < preferred.length; p++) {
                                        var idx = names.indexOf(preferred[p])
                                        if (idx >= 0) { defIndex = idx; break }
                                    }
                                    projectItem.composeFileNames     = names
                                    projectItem.composeFilePaths     = paths
                                    projectItem.selectedComposeIndex = defIndex
                                    projectItem.selectedProfileIndex = -1
                                    projectItem.checkStatus()
                                    projectItem.fetchProfiles()
                                    projectItem.detectActive()
                                }
                            }

                            // ── Detección de lo que ya está corriendo ─────────
                            // Si el compose se levantó antes de abrir el widget (o
                            // desde la terminal), FILE y PROFILE deben reflejar eso y
                            // no el default. Docker deja en cada contenedor las
                            // labels con los archivos usados y el servicio; el
                            // profile no queda registrado, así que se deduce de qué
                            // servicios con profile están vivos.
                            // null = sin detección pendiente; "" = corriendo sin profile (NONE)
                            property var pendingProfileName: null

                            function detectActive() {
                                activeSource.connectSource("docker ps --format '{{.Label \"com.docker.compose.project.config_files\"}}|{{.Label \"com.docker.compose.service\"}}' 2>/dev/null")
                            }

                            P5Support.DataSource {
                                id: activeSource
                                engine: "executable"; connectedSources: []
                                onNewData: (sourceName, data) => {
                                    disconnectSource(sourceName)
                                    var lines = data["stdout"].trim().split("\n").filter(l => l.length > 0)
                                    var fileIdx = -1, services = []
                                    for (var i = 0; i < lines.length; i++) {
                                        var parts = lines[i].split("|")
                                        if (parts.length < 2) continue
                                        var files = parts[0].split(",")
                                        for (var j = 0; j < files.length; j++) {
                                            var k = projectItem.composeFilePaths.indexOf(files[j].trim())
                                            if (k < 0) continue
                                            // Con varios -f, vale el primero que sea de este proyecto
                                            if (fileIdx < 0) fileIdx = k
                                            if (k === fileIdx) services.push(parts[1].trim())
                                            break
                                        }
                                    }
                                    if (fileIdx < 0) return   // nada corriendo: se respeta la selección actual
                                    if (fileIdx !== projectItem.selectedComposeIndex) {
                                        projectItem.selectedComposeIndex = fileIdx
                                        projectItem.checkStatus()
                                    }
                                    serviceProfilesSource.runningServices = services
                                    serviceProfilesSource.connectSource("docker compose -f '" + projectItem.composeFilePaths[fileIdx] + "' --profile '*' config --format json 2>/dev/null")
                                }
                            }

                            P5Support.DataSource {
                                id: serviceProfilesSource
                                engine: "executable"; connectedSources: []
                                property var runningServices: []
                                onNewData: (sourceName, data) => {
                                    disconnectSource(sourceName)
                                    var cfg
                                    try { cfg = JSON.parse(data["stdout"]) } catch (e) { return }
                                    var svcs = (cfg && cfg.services) || {}
                                    var found = ""
                                    for (var i = 0; i < runningServices.length && !found; i++) {
                                        var s = svcs[runningServices[i]]
                                        if (s && s.profiles && s.profiles.length > 0) found = s.profiles[0]
                                    }
                                    // Corriendo sin servicios con profile → NONE
                                    projectItem.pendingProfileName = found
                                    projectItem.fetchProfiles()
                                }
                            }

                            P5Support.DataSource {
                                id: statusSource
                                engine: "executable"; connectedSources: []
                                onNewData: (sourceName, data) => {
                                    if (!projectItem.isStarting) {
                                        var running = data["stdout"].trim().length > 0
                                        projectItem.isRunning = running
                                        projectItem.isLoading = false
                                        if (!running) projectItem.isExpanded = false
                                    }
                                    disconnectSource(sourceName)
                                }
                            }

                            // ── Órdenes de compose (up, down, restart) ────────
                            // Se espera a que terminen para saber si fallaron: la
                            // última línea de la salida queda en la tarjeta y
                            // "Ver en terminal" repite la orden a la vista.
                            property var  failure: null      // { title, line, cmd }
                            property bool upRunning: false   // `up` sigue trabajando

                            function run(kind, title, cmd) {
                                failure = null
                                jobSource.jobs[cmd + " 2>&1"] = { kind: kind, title: title, cmd: cmd }
                                jobSource.connectSource(cmd + " 2>&1")
                            }
                            function start() {
                                isRunning  = true
                                isStarting = true
                                isExpanded = true
                                upRunning  = true
                                startupTimeoutTimer.restart()
                                run("up", "No arrancó", dockerComposeBase() + " up -d")
                                fetchContainers()
                            }
                            function stop() {
                                isStarting = false; isLoading = true; isExpanded = false
                                upRunning  = false
                                startupTimeoutTimer.stop()
                                run("down", "No se detuvo", dockerComposeBase(true) + " down")
                            }
                            function restartService(name) {
                                isLoading = true
                                run("restart", "No se reinició " + name, dockerComposeBase() + " restart " + name)
                            }

                            P5Support.DataSource {
                                id: jobSource
                                engine: "executable"; connectedSources: []
                                property var jobs: ({})
                                onNewData: (sourceName, data) => {
                                    disconnectSource(sourceName)
                                    var job = jobs[sourceName]
                                    delete jobs[sourceName]
                                    if (!job) return
                                    // Un `up` que Detener dejó a medias no es un fallo.
                                    if (job.kind === "up" && !projectItem.upRunning) return
                                    if (job.kind === "up") projectItem.upRunning = false
                                    if (data["exit code"] === 0) {
                                        if (job.kind === "up") projectItem.fetchContainers()
                                        else projectItem.checkStatus()
                                        return
                                    }
                                    var lines = String(data["stdout"] || "").replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "")
                                                .split("\n").map(l => l.trim()).filter(l => l.length > 0)
                                    projectItem.failure = {
                                        title: job.title, cmd: job.cmd,
                                        line: lines.length > 0 ? lines[lines.length - 1]
                                                               : "Terminó con el código " + data["exit code"]
                                    }
                                    projectItem.isStarting = false
                                    startupTimeoutTimer.stop()
                                    projectItem.checkStatus()
                                }
                            }

                            P5Support.DataSource {
                                id: containersSource
                                engine: "executable"; connectedSources: []
                                onNewData: (sourceName, data) => {
                                    var lines = data["stdout"].trim().split("\n").filter(l => l.length > 0)
                                    var containers = []
                                    for (var i = 0; i < lines.length; i++) {
                                        var parts = lines[i].split("|")
                                        if (parts.length >= 2)
                                            containers.push({ service: parts[0].trim(), state: parts[1].trim(), ports: parts.length > 2 ? parts[2].trim() : "" })
                                    }
                                    projectItem.containerList = containers
                                    disconnectSource(sourceName)
                                    if (projectItem.isStarting && !projectItem.upRunning && containers.length > 0) {
                                        var allSettled = containers.every(function(c) {
                                            return c.state === "running" || c.state === "exited" || c.state === "dead"
                                        })
                                        if (allSettled) {
                                            projectItem.isStarting = false
                                            startupTimeoutTimer.stop()
                                            projectItem.isRunning = containers.some(function(c) { return c.state === "running" })
                                        }
                                    }
                                }
                            }

                            P5Support.DataSource {
                                id: profilesSource
                                engine: "executable"; connectedSources: []
                                onNewData: (sourceName, data) => {
                                    var lines = data["stdout"].trim().split("\n").filter(l => l.length > 0)
                                    projectItem.composeProfiles = lines
                                    if (projectItem.pendingProfileName !== null) {
                                        projectItem.selectedProfileIndex = lines.indexOf(projectItem.pendingProfileName)
                                        projectItem.pendingProfileName = null
                                    } else if (projectItem.selectedProfileIndex >= lines.length) projectItem.selectedProfileIndex = -1
                                    disconnectSource(sourceName)
                                }
                            }

                            function checkStatus() {
                                statusSource.connectSource(dockerComposeBase() + " ps --status running -q 2>/dev/null")
                            }
                            function fetchContainers() {
                                containersSource.connectSource(dockerComposeBase() + " ps --format '{{.Service}}|{{.State}}|{{.Ports}}' 2>/dev/null")
                            }
                            function fetchProfiles() {
                                profilesSource.connectSource(dockerComposeBase() + " config --profiles 2>/dev/null")
                            }

                            // ── Timers ────────────────────────────────────────
                            Timer {
                                id: refreshTimer; interval: 3000; repeat: true
                                running: root.expanded && dockerFiles.count > 0 && !projectItem.isStarting && !projectItem.isLoading
                                // También en plegado: la fila de meta necesita cuántos
                                // servicios y qué puertos hay vivos.
                                onTriggered: {
                                    projectItem.checkStatus()
                                    if (projectItem.isExpanded || projectItem.isRunning) projectItem.fetchContainers()
                                }
                            }
                            Timer {
                                id: startupPollTimer; interval: 1000; repeat: true
                                running: projectItem.isStarting
                                onTriggered: projectItem.fetchContainers()
                            }
                            Timer {
                                id: startupTimeoutTimer; interval: 60000; repeat: false
                                onTriggered: {
                                    // Descargar imágenes puede llevar minutos.
                                    if (projectItem.upRunning) { restart(); return }
                                    projectItem.isStarting = false
                                    projectItem.isRunning  = projectItem.containerList.some(function(c) { return c.state === "running" })
                                }
                            }

                            Connections {
                                target: root
                                function onExpandedChanged() {
                                    if (root.expanded) {
                                        if (dockerFiles.count > 0 && !projectItem.isStarting) {
                                            projectItem.checkStatus()
                                            projectItem.detectActive()
                                        }
                                    } else {
                                        editorPick.close(); composePick.close(); profilePick.close()
                                        fullRep.draggedIndex = -1; fullRep.dropTargetIndex = -1
                                    }
                                }
                            }

                            // Drop indicator top — destino del drop
                            Rectangle {
                                visible: fullRep.dragEnabled && fullRep.draggedIndex !== -1 &&
                                         fullRep.dropTargetIndex === origIndex && fullRep.draggedIndex !== origIndex
                                width: parent.width; height: 2; color: root.pal.accent
                            }

                            // ── CARD ──────────────────────────────────────────
                            Rectangle {
                                width: parent.width
                                height: cardCol.implicitHeight
                                color: cardHover.hovered ? Qt.alpha(root.pal.hover, 0.45) : "transparent"
                                border.color: root.pal.line
                                border.width: 1
                                opacity: fullRep.draggedIndex === origIndex ? 0.3 : 1.0
                                Behavior on opacity { NumberAnimation { duration: 100 } }
                                HoverHandler { id: cardHover }

                                // Filete verde: el estado se escanea sin leer. Late al arrancar.
                                Rectangle {
                                    visible: projectItem.live
                                    width: 2; height: parent.height
                                    color: root.pal.positive
                                    SequentialAnimation on opacity {
                                        running: projectItem.isStarting; loops: Animation.Infinite
                                        alwaysRunToEnd: true
                                        NumberAnimation { to: 0.25; duration: 600; easing.type: Easing.InOutQuad }
                                        NumberAnimation { to: 1.0;  duration: 600; easing.type: Easing.InOutQuad }
                                    }
                                }

                                ColumnLayout {
                                    id: cardCol
                                    width: parent.width
                                    spacing: 0

                                    // ── Nombre + estado ───────────────────────
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 12; Layout.rightMargin: 10; Layout.topMargin: 8
                                        spacing: 8

                                        // Drag handle
                                        Glyph {
                                            visible: fullRep.dragEnabled && fullRep.searchText === ""
                                            name: "grip"
                                            color: dragArea.containsMouse ? root.pal.accent : root.pal.muted
                                            MouseArea {
                                                id: dragArea; anchors.fill: parent; anchors.margins: -4
                                                hoverEnabled: true; preventStealing: true
                                                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                                onPressed: { fullRep.draggedIndex = origIndex; fullRep.dropTargetIndex = origIndex }
                                                onPositionChanged: (mouse) => {
                                                    if (!pressed) return
                                                    var gy = dragArea.mapToGlobal(mouse.x, mouse.y).y
                                                    var n  = projectsRepeater.count
                                                    var newTarget = n
                                                    for (var i = 0; i < n; i++) {
                                                        var itm = projectsRepeater.itemAt(i)
                                                        if (!itm) continue
                                                        if (gy < itm.mapToGlobal(0, 0).y + itm.height / 2) { newTarget = itm.origIndex; break }
                                                    }
                                                    fullRep.dropTargetIndex = newTarget
                                                }
                                                onReleased: {
                                                    var from = fullRep.draggedIndex, drop = fullRep.dropTargetIndex
                                                    var n = Plasmoid.configuration.projects.length
                                                    if (from !== -1 && drop !== -1 && from !== drop) {
                                                        var to = Math.max(0, Math.min((from < drop) ? drop - 1 : drop, n - 1))
                                                        root.moveProject(from, to)
                                                    }
                                                    fullRep.draggedIndex = -1; fullRep.dropTargetIndex = -1
                                                }
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: root.projectName(projectPath)
                                            textFormat: Text.PlainText
                                            font { family: root.pal.cond; pixelSize: 18; bold: true; letterSpacing: 0.3 }
                                            color: root.pal.text
                                            elide: Text.ElideRight
                                        }

                                        // Solo los proyectos con compose tienen un estado que contar.
                                        Rectangle {
                                            visible: dockerFiles.count > 0
                                            implicitWidth: 7; implicitHeight: 7
                                            color: projectItem.isRunning ? root.pal.positive : "transparent"
                                            border.width: projectItem.isRunning ? 0 : 1
                                            border.color: projectItem.isStarting ? root.pal.positive : root.pal.muted
                                        }
                                        Mono {
                                            visible: dockerFiles.count > 0
                                            text: projectItem.isStarting ? "ARRANCANDO" :
                                                  projectItem.isLoading  ? "ESPERA" :
                                                  projectItem.isRunning  ? "ACTIVO" : "APAGADO"
                                            font.bold: projectItem.live
                                            color: projectItem.live ? root.pal.positive : root.pal.muted
                                        }
                                        Btn {
                                            visible: projectItem.live
                                            implicitHeight: 22
                                            pal: root.pal
                                            icon: projectItem.isExpanded ? "up" : "down"
                                            tip: projectItem.isExpanded ? "Ocultar servicios" : "Ver servicios"
                                            onClicked: {
                                                projectItem.isExpanded = !projectItem.isExpanded
                                                if (projectItem.isExpanded) projectItem.fetchContainers()
                                            }
                                        }
                                    }

                                    // ── Ruta + abrir ──────────────────────────
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 12; Layout.rightMargin: 10; Layout.topMargin: 2
                                        Layout.bottomMargin: dockerFiles.count > 0 ? 0 : 9
                                        spacing: 6
                                        Mono {
                                            Layout.fillWidth: true
                                            text: projectPath.replace(/^\/home\/[^/]+/, "~")
                                            elide: Text.ElideMiddle
                                        }
                                        Pick {
                                            id: editorPick
                                            visible: fullRep.editorSelectorEnabled
                                            implicitHeight: 26
                                            pal: root.pal; host: fullRep
                                            options: root.editorOptions.map(e => e.name)
                                            currentIndex: root.editorOptions.findIndex(e => e.cmd === projectItem.currentEditor)
                                            text: options[currentIndex] ?? "Code"
                                            menuWidth: 170
                                            onPicked: (i) => projectItem.setEditor(root.editorOptions[i].cmd)
                                        }
                                        Btn {
                                            visible: fullRep.deleteEnabled
                                            pal: root.pal; danger: true; icon: "trash"; text: "Quitar"
                                            tip: "Quitar de la lista"
                                            confirm: true
                                            onActivated: root.removeProject(origIndex)
                                        }
                                        Btn {
                                            pal: root.pal; icon: "open"; text: "Abrir"
                                            tip: "Abrir en editor"
                                            onClicked: { root.openProject(projectPath, projectItem.currentEditor); root.expanded = false }
                                        }
                                    }

                                    // ── Servicios vivos y puertos publicados ──
                                    Mono {
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 12; Layout.rightMargin: 10; Layout.topMargin: 4
                                        visible: projectItem.isRunning && projectItem.containerList.length > 0
                                        text: projectItem.containerList.length + (projectItem.containerList.length === 1 ? " SERVICIO" : " SERVICIOS")
                                              + (projectItem.portsList.length > 0 ? "  ·  " + projectItem.portsLabel : "")
                                        color: root.pal.text
                                        HoverHandler { id: portsHov }
                                        PlasmaComponents.ToolTip {
                                            text: projectItem.portsList.join("   ")
                                            visible: portsHov.hovered && projectItem.portsList.length > 3
                                        }
                                    }

                                    // ── Compose: archivo, profile y acciones ──
                                    RowLayout {
                                        visible: dockerFiles.count > 0
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 12; Layout.rightMargin: 10; Layout.topMargin: 6; Layout.bottomMargin: 9
                                        spacing: 6

                                        Pick {
                                            id: composePick
                                            Layout.fillWidth: true
                                            Layout.maximumWidth: implicitWidth
                                            Layout.minimumWidth: 40
                                            implicitHeight: 26
                                            pal: root.pal; host: fullRep
                                            options: projectItem.composeFileNames
                                            currentIndex: projectItem.selectedComposeIndex
                                            locked: projectItem.isLoading || projectItem.isStarting
                                            menuWidth: 220
                                            onPicked: (i) => {
                                                projectItem.selectedComposeIndex = i
                                                projectItem.selectedProfileIndex = -1
                                                projectItem.isExpanded = false
                                                projectItem.isRunning  = false
                                                projectItem.checkStatus()
                                                projectItem.fetchProfiles()
                                            }
                                        }
                                        // PROFILE — servicios como el ngrok de jomely viven detrás de un
                                        // profile no activo por defecto; sin este selector eran invisibles.
                                        Pick {
                                            id: profilePick
                                            visible: projectItem.composeProfiles.length > 0
                                            Layout.fillWidth: true
                                            Layout.maximumWidth: implicitWidth
                                            Layout.minimumWidth: 40
                                            implicitHeight: 26
                                            pal: root.pal; host: fullRep
                                            options: ["sin perfil"].concat(projectItem.composeProfiles)
                                            currentIndex: projectItem.selectedProfileIndex + 1
                                            locked: projectItem.isLoading || projectItem.isStarting
                                            menuWidth: 160
                                            onPicked: (i) => {
                                                projectItem.selectedProfileIndex = i - 1
                                                projectItem.isExpanded = false
                                                projectItem.isRunning  = false
                                                projectItem.checkStatus()
                                            }
                                        }
                                        Item { Layout.fillWidth: true; Layout.minimumWidth: 0 }

                                        Btn {
                                            visible: !projectItem.isLoading && !projectItem.isStarting
                                            pal: root.pal; icon: "pull"; text: "Actualizar"
                                            tip: "Descargar las imágenes nuevas (docker compose pull)"
                                            onClicked: executable.exec("konsole --workdir '" + projectPath + "' --hold -e sh -c \"" + projectItem.dockerComposeBase() + " pull\"")
                                        }
                                        Btn {
                                            visible: !projectItem.isLoading && !projectItem.isRunning && !projectItem.isStarting
                                            pal: root.pal; primary: true; icon: "play"; text: "Iniciar"
                                            tip: "Iniciar Docker Compose"
                                            onClicked: projectItem.start()
                                        }
                                        Btn {
                                            visible: !projectItem.isLoading && projectItem.live
                                            pal: root.pal; danger: true; icon: "stop"; text: "Detener"
                                            tip: "Detener Docker Compose"
                                            confirm: true
                                            onActivated: projectItem.stop()
                                        }
                                    }

                                    // ── Fallo de la última orden ──────────────
                                    Rectangle {
                                        visible: projectItem.failure !== null
                                        Layout.fillWidth: true
                                        implicitHeight: failCol.implicitHeight + 16
                                        color: Qt.alpha(root.pal.negative, 0.14)
                                        Rectangle { width: parent.width; height: 1; color: root.pal.negative }
                                        RowLayout {
                                            anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
                                            spacing: 6
                                            ColumnLayout {
                                                id: failCol
                                                Layout.fillWidth: true
                                                spacing: 2
                                                Text {
                                                    text: projectItem.failure ? projectItem.failure.title : ""
                                                    textFormat: Text.PlainText
                                                    font { family: root.pal.sans; pixelSize: 13; weight: Font.DemiBold }
                                                    color: root.pal.text
                                                }
                                                Mono {
                                                    Layout.fillWidth: true
                                                    text: projectItem.failure ? projectItem.failure.line : ""
                                                    color: root.pal.text
                                                    wrapMode: Text.Wrap
                                                    maximumLineCount: 3
                                                }
                                            }
                                            Btn {
                                                pal: root.pal; icon: "term"; text: "Ver en terminal"
                                                tip: "Repetir la orden en una terminal"
                                                onClicked: executable.exec("konsole --workdir '" + projectPath + "' --hold -e sh -c \"" + projectItem.failure.cmd + "\"")
                                            }
                                            Btn {
                                                pal: root.pal; icon: "x"; tip: "Descartar el aviso"
                                                onClicked: projectItem.failure = null
                                            }
                                        }
                                    }

                                    // ── SERVICES PANEL ────────────────────────
                                    ColumnLayout {
                                        visible: projectItem.isExpanded && projectItem.live
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.pal.line }
                                        Mono {
                                            leftPadding: 12; topPadding: 8; bottomPadding: 6
                                            text: "// SERVICIOS " + projectItem.containerList.length
                                            font.letterSpacing: 1.2
                                        }
                                        Mono {
                                            visible: projectItem.isStarting && projectItem.containerList.length === 0
                                            leftPadding: 12; bottomPadding: 10
                                            text: "Arrancando servicios…"
                                        }

                                        Repeater {
                                            model: projectItem.containerList
                                            delegate: Item {
                                                id: svcRow
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 36

                                                readonly property var    svc:       modelData
                                                readonly property bool   up:        svc.state === "running"
                                                readonly property bool   isSettled: up || svc.state === "exited" || svc.state === "dead"
                                                readonly property bool   isPending: projectItem.isStarting && !isSettled
                                                readonly property string port:      root.extractFirstPort(svc.ports)

                                                Rectangle { width: parent.width; height: 1; color: root.pal.line }

                                                RowLayout {
                                                    anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
                                                    spacing: 8

                                                    Rectangle {
                                                        implicitWidth: 7; implicitHeight: 7
                                                        color: svcRow.isPending ? root.pal.muted :
                                                               svcRow.up ? root.pal.positive : root.pal.negative
                                                        SequentialAnimation on opacity {
                                                            running: svcRow.isPending; loops: Animation.Infinite
                                                            alwaysRunToEnd: true
                                                            NumberAnimation { to: 0.2; duration: 500 }
                                                            NumberAnimation { to: 1.0; duration: 500 }
                                                        }
                                                    }
                                                    Mono {
                                                        Layout.fillWidth: true
                                                        Layout.minimumWidth: 50
                                                        text: svcRow.svc.service
                                                        font.pixelSize: 12; font.bold: true
                                                        color: root.pal.text
                                                        opacity: svcRow.isPending ? 0.5 : 1.0
                                                    }
                                                    // "running" ya lo dice el cuadro verde.
                                                    Mono {
                                                        visible: !svcRow.up
                                                        text: svcRow.svc.state.toUpperCase()
                                                        color: svcRow.isPending ? root.pal.muted : root.pal.negative
                                                    }
                                                    Mono {
                                                        visible: svcRow.port.length > 0
                                                        Layout.maximumWidth: 110
                                                        text: ":" + svcRow.port
                                                    }

                                                    Row {
                                                        spacing: 4
                                                        visible: !svcRow.isPending
                                                        Repeater {
                                                            model: [
                                                                { id: "log",     tip: "Ver logs",           show: true },
                                                                { id: "restart", tip: "Reiniciar",          show: true },
                                                                { id: "term",    tip: "Abrir terminal",     show: svcRow.up },
                                                                { id: "box",     tip: "Construir imagen",   show: true },
                                                                { id: "globe",   tip: "Abrir en navegador", show: svcRow.up && svcRow.svc.ports.length > 0 }
                                                            ]
                                                            Btn {
                                                                required property var modelData
                                                                visible: modelData.show
                                                                pal: root.pal
                                                                icon: modelData.id; tip: modelData.tip
                                                                implicitWidth: 26; implicitHeight: 24
                                                                onClicked: {
                                                                    var base = projectItem.dockerComposeBase()
                                                                    var name = svcRow.svc.service
                                                                    var konsole = "konsole --workdir '" + projectPath + "'"
                                                                    if (modelData.id === "log") executable.exec(konsole + " --hold -e sh -c \"" + base + " logs -f " + name + "\"")
                                                                    else if (modelData.id === "restart") projectItem.restartService(name)
                                                                    else if (modelData.id === "term") executable.exec(konsole + " -e sh -c \"" + base + " exec " + name + " sh\"")
                                                                    else if (modelData.id === "box") executable.exec(konsole + " --hold -e sh -c \"" + base + " build " + name + "\"")
                                                                    else {
                                                                        var m = /:(\d+)->/.exec(svcRow.svc.ports)
                                                                        if (m) Qt.openUrlExternally("http://localhost:" + m[1])
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Drop indicator bottom
                            Rectangle {
                                visible: fullRep.dragEnabled && fullRep.draggedIndex !== -1 &&
                                         fullRep.dropTargetIndex === Plasmoid.configuration.projects.length &&
                                         origIndex === Plasmoid.configuration.projects.length - 1
                                width: parent.width; height: 2; color: root.pal.accent
                            }
                        }
                    }
                }
            }

            // ── FOOTER ──────────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 32
                color: root.pal.footer
                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    spacing: 7
                    Rectangle {
                        implicitWidth: 7; implicitHeight: 7
                        color: fullRep.runningCount > 0 ? root.pal.positive : "transparent"
                        border.width: fullRep.runningCount > 0 ? 0 : 1
                        border.color: root.pal.muted
                    }
                    Mono {
                        Layout.fillWidth: true
                        text: fullRep.runningCount === 0 ? "NADA CORRIENDO"
                            : fullRep.runningCount === 1 ? "1 PROYECTO CORRIENDO"
                            : fullRep.runningCount + " PROYECTOS CORRIENDO"
                    }
                    Mono {
                        visible: fullRep.searchText !== ""
                        text: fullRep.filteredProjects.length + " DE " + Plasmoid.configuration.projects.length
                    }
                }
            }
        }
    }
}
