import QtQuick

// Lista vertical accesible.
//   - Pasar el dedo por un elemento: dice "2 de 7: ...".
//   - Doble toque: elige ese elemento (señal elegido).
//   - Deslizar con dos dedos arriba / abajo: va al elemento anterior / siguiente (Exploracion.qml).
ListView {
    id: lv
    property string nombre: 'Lista'
    property var textos: []
    property string vacia: 'No hay nada para mostrar'
    signal elegido(int i)

    clip: true
    spacing: app.fs * 0.3
    currentIndex: 0
    boundsBehavior: Flickable.StopAtBounds
    model: textos
    Accessible.ignored: true

    readonly property string voz: count === 0 ? nombre + '. ' + vacia
                                              : nombre + '. ' + (currentIndex + 1) + ' de ' + count + ': ' + app.paraVoz(textos[currentIndex])
    function activar() { if (count > 0) elegido(currentIndex) }
    function siguiente() { mover(1) }
    function anterior() { mover(-1) }
    function mover(n) {
        if (count === 0) { app.hablar(vacia); return }
        let i = Math.max(0, Math.min(count - 1, currentIndex + n))
        if (i === currentIndex) {
            app.hablar(n > 0 ? 'Final de la lista. ' + app.paraVoz(textos[i]) : 'Principio de la lista. ' + app.paraVoz(textos[i]))
            return
        }
        currentIndex = i
        positionViewAtIndex(i, ListView.Contain)
        app.hablar((i + 1) + ' de ' + count + ': ' + app.paraVoz(textos[i]))
    }

    delegate: Rectangle {
        id: dlg
        width: lv.width
        height: Math.max(app.fs * 3.2, txt.implicitHeight + app.fs)
        color: ListView.isCurrentItem ? '#222222' : 'black'
        border.color: 'white'
        border.width: ListView.isCurrentItem ? 6 : 3
        radius: app.fs * 0.3
        Accessible.ignored: true
        readonly property string voz: (index + 1) + ' de ' + lv.count + ': ' + app.paraVoz(modelData) +
                                      (apps.vozDetallada ? '. Tocá dos veces para elegir' : '')
        function activar() {
            lv.currentIndex = index
            lv.elegido(index)
        }
        Text {
            id: txt
            anchors.verticalCenter: parent.verticalCenter
            x: app.fs * 0.4
            width: parent.width - app.fs * 0.8
            text: modelData
            color: 'white'
            font.pixelSize: app.fs
            font.bold: true
            wrapMode: Text.WordWrap
            Accessible.ignored: true
        }
    }
}
