import QtQuick

// Sombra accesible: copia invisible y SIN GIRAR de un control, para que el
// MODO EXPLORACIÓN funcione también con TalkBack prendido.
//
// 1) Por qué sin girar: Qt calcula el rectángulo de accesibilidad de un elemento
//    tomando su esquina (0,0) ya girada y sumándole el ancho y alto SIN girar. En
//    los elementos con rotation (las listas de Hegel tienen -180, y toda la app
//    gira 90° con la pantalla horizontal) TalkBack los buscaba en otro lugar.
//    La sombra se ubica exactamente donde se VE el control (mapToItem tiene en
//    cuenta el giro). El control real va con Accessible.ignored: true.
//
// 2) Por qué hace falta: con TalkBack prendido Qt NO le pasa a QML el movimiento
//    del dedo (lo usa solo para TalkBack), así que la capa de Exploracion.qml no
//    se entera. Pero cuando TalkBack enfoca un elemento (al pasar el dedo encima o
//    al deslizar a los costados), Qt le da el foco a ese elemento. La sombra lo
//    detecta (onActiveFocusChanged) y hace lo mismo que el modo exploración:
//    marca el control con el marco naranja y muestra lo que se dice.
//
// La sombra toma todo del control real:
//   - lo que se lee: su "voz" (o su texto si no tiene voz)
//   - doble toque: su activar()
//   - deslizar arriba / abajo con un dedo: su subir() / bajar() (o derecha() / izquierda())
//
// Uso: Sombra { de: miControl; Accessible.role: Accessible.Button }
// No dibuja nada ni recibe toques: sin TalkBack no cambia nada.

Item {
    id: s
    property Item de: null              // control real
    property bool activa: true          // false para ocultarla (por ejemplo, con Herramientas abierta)
    property var exploracion: null      // capa del modo exploración (para el marco y el cartel)

    // Lo que se lee: la misma "voz" del modo exploración, sin el tipo del
    // principio ("Botón, ...") porque TalkBack ya dice el tipo al final
    readonly property string texto: {
        if (!de) return ""
        let v = (typeof de.voz === "string" && de.voz !== "") ? de.voz : (typeof de.text === "string" ? de.text : "")
        v = String(v).replace(/^(Botón|Control deslizante|Casilla), /, "").replace(/<br>/g, ". ")
        // Si es una lista (o está adentro de una): cómo recorrerla con dos dedos
        if (exploracion && typeof exploracion.listaDe === "function") {
            let l = exploracion.listaDe(de)
            if (l && v.indexOf("dos dedos") < 0) {
                let n = l.count, o = l.orientation, rot = l.rotation   // para que se actualice
                let a = exploracion.ayudaLista(l)
                v = v === "" ? a : v + ". " + a
            }
        }
        return v
    }

    visible: activa && de !== null && de.visible
    Accessible.name: texto
    Accessible.focusable: true
    Accessible.onPressAction: s.hacer("activar")
    Accessible.onToggleAction: s.hacer("activar")
    Accessible.onIncreaseAction: s.hacer("subir") || s.hacer("derecha")
    Accessible.onDecreaseAction: s.hacer("bajar") || s.hacer("izquierda")

    function hacer(f) {
        if (de && typeof de[f] === "function") { de[f](); return true }
        return false
    }

    // TalkBack enfocó este control: mostrarlo como en el modo exploración
    onActiveFocusChanged: {
        if (activeFocus && exploracion) exploracion.mostrar(de, texto)
    }

    function ubicar() {
        if (!de || !parent) return
        let r = de.mapToItem(parent, 0, 0, de.width, de.height)
        x = r.x; y = r.y
        width = Math.max(1, r.width)
        height = Math.max(1, r.height)
    }

    Component.onCompleted: ubicar()
    onVisibleChanged: if (visible) ubicar()

    Connections {
        target: s.de
        function onXChanged() { s.ubicar() }
        function onYChanged() { s.ubicar() }
        function onWidthChanged() { s.ubicar() }
        function onHeightChanged() { s.ubicar() }
    }

    // Por si se mueve algo de más arriba (giro de la pantalla, cambio de tamaño)
    Timer {
        interval: 500
        repeat: true
        running: s.visible
        onTriggered: s.ubicar()
    }
}
