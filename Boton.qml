import QtQuick

// Botón grande para Paula: fondo negro, borde blanco, texto blanco en negrita.
// Funciona con el modo exploración (Exploracion.qml):
//   - pasar el dedo: dice su "voz"
//   - doble toque: llama a activar()
// Con TalkBack, su sombra (Sombra.qml) hace lo mismo.
//
//   texto: lo que se ve y se dice
//   ayuda: explicación extra (solo con "voz que explica" activada)
//   tipo:  'Botón', 'Casilla', o '' para textos que solo informan
Rectangle {
    id: b
    property string texto: ''
    property string ayuda: ''
    property string tipo: 'Botón'
    property bool marcado: false
    property bool conMarco: true
    property real tam: app.fs
    property int alinear: Text.AlignHCenter
    signal activado()

    // Solo lo que dice el botón y qué hace (sin "Botón, ..."): así lo pidió Paula
    readonly property string voz: app.paraVoz(texto) +
                                  (ayuda !== '' && apps.vozDetallada ? '. ' + ayuda : '')
    function activar() { b.activado() }

    color: marcado ? 'white' : 'black'
    border.color: 'white'
    border.width: conMarco ? 3 : 0
    radius: app.fs * 0.3
    Accessible.ignored: true

    Text {
        anchors.fill: parent
        anchors.margins: app.fs * 0.3
        text: b.texto
        color: b.marcado ? 'black' : 'white'
        font.pixelSize: b.tam
        font.bold: true
        wrapMode: Text.WordWrap
        horizontalAlignment: b.alinear
        verticalAlignment: Text.AlignVCenter
        fontSizeMode: Text.Fit
        minimumPixelSize: 12
        Accessible.ignored: true
    }
}
