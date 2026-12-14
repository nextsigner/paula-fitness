import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore
import unik.Unik 1.0

// PAULA FITNESS
// App de entrenamiento para Paula (judo paralímpico), hecha para usarse sin mirar:
// modo exploración siempre activo (igual que hegel) y compatible con TalkBack.
//   - Pasar un dedo por la pantalla: dice qué hay debajo.
//   - Doble toque: activa.
//   - Listas: deslizar con dos dedos hacia arriba o hacia abajo.
// Rutinas: carpeta rutinas/, archivos Paula_<n>.json (plan progresivo de 3 meses).
// Registro: base SQLite paula-fitness.sqlite (tabla registros: fecha, json).
Window {
    id: app
    width: Qt.platform.os === 'android' ? 640 : 608
    height: Qt.platform.os === 'android' ? 480 : 1080
    visible: true
    visibility: Qt.platform.os === 'android' ? Window.FullScreen : Window.Windowed
    title: 'Paula Fitness'
    color: 'black'

    readonly property string usuario: 'Paula'
    property real fs: Math.min(width, height) * 0.055
    property string vista: 'inicio'     // inicio, rutinas, clase, registrar, cantidad, registro, confirmar, ayuda
    property bool sqlOpen: false
    property string errores: ''

    // ---------- Accesibilidad (objeto de Runik) ----------
    readonly property bool hayRunik: typeof accesibilidad !== 'undefined'
    readonly property bool hayTalkback: hayRunik && accesibilidad.talkback === true
    readonly property bool hayVoz: hayRunik && typeof accesibilidad.decir === 'function'
    property var ttsUi: null            // voz de respaldo (computadora, sin Runik)

    property var diasSemana: ['domingo', 'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado']
    property var mesesNombre: ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto',
                               'septiembre', 'octubre', 'noviembre', 'diciembre']

    // ---------- Rutinas ----------
    property var listaRutinas: []

    // ---------- Actividades que se registran a mano (solo físicas) ----------
    property var actividades: [
        { id: 'judo_entrenamiento', nombre: 'Judo, entrenamiento', unidad: 'minutos', paso: 15, def: 90, min: 15, max: 300 },
        { id: 'judo_competencia', nombre: 'Judo, competencia o torneo', unidad: 'combates', paso: 1, def: 3, min: 1, max: 20 },
        { id: 'caminata', nombre: 'Caminata', unidad: 'minutos', paso: 5, def: 30, min: 5, max: 300 },
        { id: 'trote', nombre: 'Trote', unidad: 'minutos', paso: 5, def: 20, min: 5, max: 180 },
        { id: 'bicicleta_fija', nombre: 'Bicicleta fija', unidad: 'minutos', paso: 5, def: 20, min: 5, max: 180 },
        { id: 'natacion', nombre: 'Natación', unidad: 'minutos', paso: 5, def: 30, min: 5, max: 180 },
        { id: 'estiramientos', nombre: 'Estiramientos o yoga', unidad: 'minutos', paso: 5, def: 15, min: 5, max: 120 },
        { id: 'peso', nombre: 'Peso corporal', unidad: 'kilos', paso: 0.5, def: 60, min: 30, max: 150 },
        { id: 'cintura', nombre: 'Medida de cintura', unidad: 'centímetros', paso: 0.5, def: 80, min: 40, max: 150 }
    ]

    // ---------- Pantalla "cantidad" ----------
    property var actElegida: null
    property real valor: 0
    property int diasAtras: 0       // 0 hoy, 1 ayer, 2 anteayer

    // ---------- Pantalla "registro" ----------
    property date diaRegistro: new Date()
    property var registrosDia: []   // [{id, j}]

    // ---------- Pantalla "confirmar" ----------
    property string pregunta: ''
    property var accionSi: null
    property string vistaNo: 'inicio'

    Settings {
        id: apps
        category: 'paula_fitness'
        property string inicioPlan: ''      // 'aaaa-mm-dd' del primer día del plan
        property string ultimaRutina: ''    // última rutina A, B o C terminada (para "Entrenar hoy")
        property bool vozDetallada: true    // la voz explica para qué sirve cada control
        property int tiempoDoble: 1         // 0 normal, 1 lento, 2 muy lento (doble toque)
    }

    Connections {
        target: typeof qmlErrorLogger !== 'undefined' ? qmlErrorLogger : null
        ignoreUnknownSignals: true
        function onMessagesChanged() {
            let msg = '' + qmlErrorLogger.messages[qmlErrorLogger.messages.length - 1]
            let omitir = msg.indexOf('QSqlQuery:') >= 0 || (msg.indexOf('QSslSocket') >= 0 && msg.indexOf('device not open') >= 0)
            if (!omitir) { app.errores += msg + '\n'; console.log('paula-fitness: ' + msg) }
        }
    }

    // =====================================================================
    // Pantallas
    // =====================================================================
    // Siempre vertical: si el teléfono se pone apaisado, todo se gira para que
    // la pantalla quede igual que con el teléfono parado (los botones no cambian de lugar).
    Item {
        id: giro
        readonly property bool apaisado: Qt.platform.os === 'android' && app.width > app.height
        width: apaisado ? app.height : app.width
        height: apaisado ? app.width : app.height
        anchors.centerIn: parent
        rotation: !apaisado ? 0 : (Screen.orientation === Qt.InvertedLandscapeOrientation ? 90 : -90)

    Item {
        id: xApp
        anchors.fill: parent
        anchors.margins: app.fs * 0.3
        anchors.topMargin: app.fs * 0.3 + (giro.apaisado ? 0 : SafeArea.margins.top)
        anchors.bottomMargin: app.fs * 0.3 + (giro.apaisado ? 0 : SafeArea.margins.bottom)

    // Zona de las pantallas (arriba de la barra de abajo)
    Item {
        id: zona
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: barra.top
        anchors.bottomMargin: app.fs * 0.3

        // ---------------- INICIO ----------------
        ColumnLayout {
            id: pInicio
            anchors.fill: parent
            spacing: app.fs * 0.3
            visible: app.vista === 'inicio'
            property var controles: [tInicio, bHoy, bElegir, bRegistrar, bRegistro, bAyuda]
            Boton {
                id: tInicio
                tipo: ''
                conMarco: false
                Layout.fillWidth: true
                Layout.preferredHeight: xApp.height * 0.14
                tam: app.fs * 1.3
                texto: 'Hola, Paula\n' + app.textoPlanCorto()
                onActivado: app.hablar(app.textoPlan())
            }
            Boton {
                id: bHoy
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 2
                Layout.verticalStretchFactor: 2
                tam: app.fs * 1.6
                texto: 'Entrenar hoy'
                ayuda: app.rutinaDeHoy() ? 'Te toca: ' + app.rutinaDeHoy().nombre : 'No encontré las rutinas'
                onActivado: {
                    let rh = app.rutinaDeHoy()
                    if (rh) clase.abrir(rh)
                    else app.hablar('No encontré las rutinas en la carpeta rutinas.')
                }
            }
            Boton {
                id: bElegir
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1
                texto: 'Elegir otra rutina'
                ayuda: 'Todas las rutinas del plan, también la de movilidad antes del judo'
                onActivado: app.irA('rutinas')
            }
            Boton {
                id: bRegistrar
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1
                texto: 'Registrar actividad'
                ayuda: 'Anotá judo, caminatas, tu peso o tu cintura'
                onActivado: app.irA('registrar')
            }
            Boton {
                id: bRegistro
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1
                texto: 'Mi registro'
                ayuda: 'Lo que hiciste cada día y el resumen de la semana'
                onActivado: { app.diaRegistro = new Date(); app.irA('registro') }
            }
            Boton {
                id: bAyuda
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1
                texto: 'Ayuda y ajustes'
                ayuda: 'Cómo se usa, cómo es el plan y qué necesitás'
                onActivado: app.irA('ayuda')
            }
        }

        // ---------------- ELEGIR RUTINA ----------------
        ColumnLayout {
            id: pRutinas
            anchors.fill: parent
            spacing: app.fs * 0.3
            visible: app.vista === 'rutinas'
            property var controles: [tRutinas, lvRutinas]
            Boton {
                id: tRutinas
                tipo: ''; conMarco: false
                Layout.fillWidth: true
                Layout.preferredHeight: app.fs * 2.5
                tam: app.fs * 1.2
                texto: 'Rutinas de Paula'
                onActivado: app.hablar(app.textoPlan())
            }
            Lista {
                id: lvRutinas
                Layout.fillWidth: true
                Layout.fillHeight: true
                nombre: 'Lista de rutinas'
                vacia: 'No hay rutinas en la carpeta rutinas'
                textos: app.listaRutinas.map(function (x) { return x.nombre + '\n' + x.descripcion })
                onElegido: (i) => clase.abrir(app.listaRutinas[i])
            }
        }

        // ---------------- CLASE ----------------
        Clase {
            id: clase
            anchors.fill: parent
            visible: app.vista === 'clase'
        }

        // ---------------- REGISTRAR ACTIVIDAD ----------------
        ColumnLayout {
            id: pRegistrar
            anchors.fill: parent
            spacing: app.fs * 0.3
            visible: app.vista === 'registrar'
            property var controles: [tRegistrar, lvActs]
            Boton {
                id: tRegistrar
                tipo: ''; conMarco: false
                Layout.fillWidth: true
                Layout.preferredHeight: app.fs * 2.5
                tam: app.fs * 1.2
                texto: '¿Qué querés registrar?'
                onActivado: app.hablar(app.paraVoz(texto))
            }
            Lista {
                id: lvActs
                Layout.fillWidth: true
                Layout.fillHeight: true
                nombre: 'Lista de actividades'
                textos: app.actividades.map(function (a) { return a.nombre })
                onElegido: (i) => app.elegirActividad(i)
            }
        }

        // ---------------- CANTIDAD ----------------
        ColumnLayout {
            id: pCantidad
            anchors.fill: parent
            spacing: app.fs * 0.3
            visible: app.vista === 'cantidad'
            property var controles: [tCantidad, bValor, bMenos, bMas, bDia]
            Boton {
                id: tCantidad
                tipo: ''; conMarco: false
                Layout.fillWidth: true
                Layout.preferredHeight: app.fs * 2.5
                tam: app.fs * 1.2
                texto: app.actElegida ? app.actElegida.nombre : ''
                onActivado: app.hablar(app.paraVoz(texto))
            }
            Boton {
                id: bValor
                tipo: ''
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 2
                tam: app.fs * 2.4
                texto: app.actElegida ? app.numeroTexto(app.valor) + ' ' + app.actElegida.unidad : ''
                ayuda: 'Para cambiarlo, usá los botones Menos y Más que están abajo'
                onActivado: app.hablar(app.numeroTexto(app.valor) + ' ' + app.actElegida.unidad)
                function subir() { app.cambiarValor(1) }
                function bajar() { app.cambiarValor(-1) }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 1.4
                spacing: app.fs * 0.3
                Boton {
                    id: bMenos
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                    tam: app.fs * 1.6
                    texto: 'Menos'
                    ayuda: app.actElegida ? 'Resta ' + app.numeroTexto(app.actElegida.paso) : ''
                    onActivado: app.cambiarValor(-1)
                }
                Boton {
                    id: bMas
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                    tam: app.fs * 1.6
                    texto: 'Más'
                    ayuda: app.actElegida ? 'Suma ' + app.numeroTexto(app.actElegida.paso) : ''
                    onActivado: app.cambiarValor(1)
                }
            }
            Boton {
                id: bDia
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 0.8
                texto: 'Día: ' + ['hoy', 'ayer', 'anteayer'][app.diasAtras]
                ayuda: 'Tocá dos veces para cambiar entre hoy, ayer y anteayer'
                onActivado: {
                    app.diasAtras = (app.diasAtras + 1) % 3
                    app.hablar('Día: ' + ['hoy', 'ayer', 'anteayer'][app.diasAtras])
                }
            }
        }

        // ---------------- MI REGISTRO ----------------
        ColumnLayout {
            id: pRegistro
            anchors.fill: parent
            spacing: app.fs * 0.3
            visible: app.vista === 'registro'
            property var controles: [tRegistro, lvRegistros, bDiaAnt, bDiaSig]
            Boton {
                id: tRegistro
                tipo: ''; conMarco: false
                Layout.fillWidth: true
                Layout.preferredHeight: app.fs * 2.5
                tam: app.fs * 1.1
                texto: app.tituloDia(app.diaRegistro)
                ayuda: 'Tocá dos veces para escuchar todo lo de este día'
                onActivado: app.leerDia()
            }
            Lista {
                id: lvRegistros
                Layout.fillWidth: true
                Layout.fillHeight: true
                nombre: 'Actividades del día'
                vacia: 'Este día no tiene actividades registradas'
                textos: app.registrosDia.map(function (x) { return app.textoRegistro(x.j) })
                onElegido: (i) => app.pedirBorrar(i)
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: xApp.height * 0.12
                spacing: app.fs * 0.3
                Boton {
                    id: bDiaAnt
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                    texto: 'Día anterior'
                    onActivado: app.moverDia(-1)
                }
                Boton {
                    id: bDiaSig
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                    texto: 'Día siguiente'
                    onActivado: app.moverDia(1)
                }
            }
        }

        // ---------------- CONFIRMAR ----------------
        ColumnLayout {
            id: pConfirmar
            anchors.fill: parent
            spacing: app.fs * 0.3
            visible: app.vista === 'confirmar'
            property var controles: [tPregunta, bSi, bNo]
            Boton {
                id: tPregunta
                tipo: ''; conMarco: false
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 1
                tam: app.fs * 1.2
                texto: app.pregunta
                onActivado: app.hablar(app.paraVoz(texto))
            }
            Boton {
                id: bSi
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1
                tam: app.fs * 1.8
                texto: 'Sí'
                onActivado: { let f = app.accionSi; app.accionSi = null; if (f) f() }
            }
            Boton {
                id: bNo
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1
                tam: app.fs * 1.8
                texto: 'No'
                onActivado: { app.accionSi = null; app.irA(app.vistaNo) }
            }
        }

        // ---------------- AYUDA Y AJUSTES ----------------
        ColumnLayout {
            id: pAyuda
            anchors.fill: parent
            spacing: app.fs * 0.3
            visible: app.vista === 'ayuda'
            property var controles: [tAyuda, lvAyuda, bVozDet, bDoble, bReiniciar]
            Boton {
                id: tAyuda
                tipo: ''; conMarco: false
                Layout.fillWidth: true
                Layout.preferredHeight: app.fs * 2.5
                tam: app.fs * 1.2
                texto: 'Ayuda'
                onActivado: app.hablar(app.paraVoz(texto))
            }
            Lista {
                id: lvAyuda
                Layout.fillWidth: true
                Layout.fillHeight: true
                nombre: 'Temas de ayuda'
                textos: app.temasAyuda.map(function (x) { return x.titulo })
                onElegido: (i) => app.hablar(app.temasAyuda[i].titulo + '. ' + app.temasAyuda[i].texto)
            }
            Boton {
                id: bVozDet
                tipo: 'Casilla'
                Layout.fillWidth: true
                Layout.preferredHeight: xApp.height * 0.11
                texto: 'Voz que explica los botones: ' + (apps.vozDetallada ? 'sí' : 'no')
                onActivado: {
                    apps.vozDetallada = !apps.vozDetallada
                    app.hablar(apps.vozDetallada ? 'Voz que explica: activada.' : 'Voz que explica: desactivada. Ahora solo digo el nombre de cada botón.')
                }
            }
            Boton {
                id: bDoble
                Layout.fillWidth: true
                Layout.preferredHeight: xApp.height * 0.11
                texto: 'Doble toque: ' + app.nombresDoble[apps.tiempoDoble]
                ayuda: 'Cuánto tiempo podés dejar entre los dos toques. Tocá dos veces para cambiarlo'
                onActivado: {
                    apps.tiempoDoble = (apps.tiempoDoble + 1) % 3
                    app.hablar('Doble toque: ' + app.nombresDoble[apps.tiempoDoble] + '. Probalo en este mismo botón.')
                }
            }
            Boton {
                id: bReiniciar
                Layout.fillWidth: true
                Layout.preferredHeight: xApp.height * 0.11
                texto: 'Empezar el plan de nuevo desde hoy'
                ayuda: 'Vuelve a la semana 1. Tu registro no se borra'
                onActivado: app.confirmar('¿Empezar el plan de 3 meses de nuevo desde hoy? Tu registro no se borra.', function () {
                    apps.inicioPlan = app.fechaIso(new Date())
                    apps.ultimaRutina = ''
                    app.irA('inicio')
                    app.hablar('Listo. Empezás la semana 1 del plan.')
                }, 'ayuda')
            }
        }
    }


    // Barra de abajo, igual en todas las pantallas: a la izquierda la acción
    // principal de la pantalla (si tiene) y abajo a la derecha, siempre, Atrás
    // (o Salir en el inicio, que cierra Runik).
    Item {
        id: barra
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: xApp.height * 0.13
        Boton {
            id: bIzq
            width: (parent.width - app.fs * 0.3) / 2
            height: parent.height
            anchors.left: parent.left
            visible: app.accionIzq !== null
            texto: app.accionIzq ? app.accionIzq.texto : ''
            ayuda: app.accionIzq ? app.accionIzq.ayuda : ''
            onActivado: if (app.accionIzq) app.accionIzq.hacer()
        }
        Boton {
            id: bAtras
            width: (parent.width - app.fs * 0.3) / 2
            height: parent.height
            anchors.right: parent.right
            tam: app.fs * 1.3
            texto: app.vista === 'inicio' ? 'Salir' : 'Atrás'
            ayuda: app.vista === 'inicio' ? 'Cierra la aplicación y Runik' : 'Vuelve a ' + app.destinoAtras()
            onActivado: app.atras()
        }
    }
    }
    }

    // Acción de la izquierda de la barra, según la pantalla
    property var accionIzq: {
        if (vista === 'clase') return { texto: 'Terminar y guardar', ayuda: 'Guarda en tu registro las series que hiciste', hacer: function () { clase.terminar() } }
        if (vista === 'cantidad') return { texto: 'Guardar', ayuda: 'Guarda la actividad en tu registro', hacer: function () { app.guardarActividad() } }
        if (vista === 'registro') return { texto: 'Resumen de la semana', ayuda: 'Rutinas, judo y minutos de los últimos 7 días, y cómo vienen tu peso y tu cintura', hacer: function () { app.hablar(app.resumenSemana()) } }
        return null
    }
    property string vistaAntesClase: 'inicio'
    function destinoAtras() {
        if (vista === 'clase') return vistaAntesClase === 'rutinas' ? 'la lista de rutinas. Tu avance queda guardado' : 'el inicio. Tu avance queda guardado'
        if (vista === 'cantidad') return 'la lista de actividades, sin guardar'
        if (vista === 'confirmar') return 'atrás sin hacer nada'
        return 'el inicio'
    }
    function atras() {
        if (vista === 'inicio') { salirDeRunik(); return }
        if (vista === 'clase') { clase.salir(); return }
        if (vista === 'cantidad') { irA('registrar'); return }
        if (vista === 'confirmar') { accionSi = null; irA(vistaNo); return }
        irA('inicio')
    }
    function salirDeRunik() {
        clase.detener()
        hablar('Hasta luego, Paula.')
        tSalir.start()
    }
    Timer { id: tSalir; interval: 1500; onTriggered: Qt.quit() }

    // Controles de la pantalla que se ve (para las sombras de TalkBack)
    property var controlesActivos: controlesDeVista().concat(accionIzq ? [bIzq, bAtras] : [bAtras])
    function controlesDeVista() {
        switch (vista) {
        case 'inicio': return pInicio.controles
        case 'rutinas': return pRutinas.controles
        case 'clase': return clase.controles
        case 'registrar': return pRegistrar.controles
        case 'cantidad': return pCantidad.controles
        case 'registro': return pRegistro.controles
        case 'confirmar': return pConfirmar.controles
        case 'ayuda': return pAyuda.controles
        }
        return []
    }

    // Modo exploración (siempre activo, como en hegel)
    Exploracion {
        id: exploracion
        activo: true
        raiz: xApp
        principal: app
        fs: app.fs
        intervaloDoble: app.msDoble[apps.tiempoDoble]
    }
    property var msDoble: [800, 1200, 1800]
    property var nombresDoble: ['normal', 'lento', 'muy lento']

    // Sombras para TalkBack (ver Sombra.qml). El orden es el de deslizar a los costados.
    Item {
        id: capaTalkback
        anchors.fill: parent
        z: 60
        Repeater {
            model: app.controlesActivos
            Sombra {
                de: modelData
                exploracion: exploracion
                Accessible.role: exploracion.esLista(modelData) ? Accessible.List
                               : (modelData.tipo === 'Casilla' ? Accessible.CheckBox
                               : (modelData.tipo === '' ? Accessible.StaticText : Accessible.Button))
            }
        }
    }

    // =====================================================================
    // Voz
    // =====================================================================
    function d(largo, corto) { return apps.vozDetallada ? largo : corto }
    function paraVoz(t) { return String(t || '').replace(/\n/g, '. ').replace(/·/g, ',').replace(/%/g, ' por ciento') }
    function mostrarDicho(t) { exploracion.dicho = t }
    function hablar(t) {
        exploracion.dicho = t
        console.log('Voz: ' + t)
        if (hayTalkback) { accesibilidad.anunciar(t); return }
        if (hayVoz) { accesibilidad.decir(t); return }
        if (!ttsUi) {
            try {
                ttsUi = Qt.createQmlObject('import QtTextToSpeech; TextToSpeech { }', app, 'ttsUi')
                try { ttsUi.locale = Qt.locale('es_AR') } catch (e) { }
            } catch (e) { ttsUi = null }
        }
        if (ttsUi) { ttsUi.stop(); ttsUi.say(t); return }
        try { xApp.Accessible.announce(t) } catch (e) { }
    }
    // Deslizar rápido a los costados donde no hay nada para cambiar
    function saltar(n) { hablar(d('Acá no hay nada para cambiar deslizando. Para activar, tocá dos veces', 'Nada')) }

    function irA(v) {
        vista = v
        let t = ''
        if (v === 'inicio') t = d('Inicio. ' + textoPlan() + ' De arriba hacia abajo: Entrenar hoy, Elegir otra rutina, Registrar actividad, Mi registro y Ayuda. Abajo a la derecha, Salir.', 'Inicio')
        else if (v === 'rutinas') { lvRutinas.currentIndex = 0; t = d('Elegir rutina. Hay ' + listaRutinas.length + ' rutinas. Recorrelas con dos dedos hacia arriba o hacia abajo y tocá dos veces para elegir.', 'Elegir rutina') }
        else if (v === 'registrar') { lvActs.currentIndex = 0; t = d('Registrar actividad. Recorré la lista con dos dedos y tocá dos veces la actividad.', 'Registrar actividad') }
        else if (v === 'registro') { cargarDia(); t = tituloDia(diaRegistro) + '. ' + (registrosDia.length === 0 ? 'Sin actividades.' : registrosDia.length + (registrosDia.length === 1 ? ' actividad.' : ' actividades.')) }
        else if (v === 'ayuda') { lvAyuda.currentIndex = 0; t = d('Ayuda y ajustes. Recorré los temas con dos dedos y tocá dos veces para escucharlos.', 'Ayuda') }
        if (t !== '') hablar(t)
    }

    // =====================================================================
    // Fechas y plan
    // =====================================================================
    function fechaClave(dt) { return dt.getDate() + '/' + (dt.getMonth() + 1) + '/' + dt.getFullYear() }   // igual que movete
    function fechaIso(dt) { return dt.getFullYear() + '-' + (dt.getMonth() + 1) + '-' + dt.getDate() }
    function desdeIso(s) { let p = s.split('-'); return new Date(parseInt(p[0]), parseInt(p[1]) - 1, parseInt(p[2])) }
    function soloDia(dt) { return new Date(dt.getFullYear(), dt.getMonth(), dt.getDate()) }
    function fechaCorta(clave) { let p = clave.split('/'); return p[0] + ' de ' + mesesNombre[parseInt(p[1]) - 1] }
    function fechaHablada(dt) { return diasSemana[dt.getDay()] + ' ' + dt.getDate() + ' de ' + mesesNombre[dt.getMonth()] }
    function tituloDia(dt) {
        let dif = Math.round((soloDia(new Date()) - soloDia(dt)) / 86400000)
        let pre = dif === 0 ? 'Hoy, ' : (dif === 1 ? 'Ayer, ' : '')
        return pre + fechaHablada(dt)
    }

    function estadoPlan() {
        let ini = apps.inicioPlan === '' ? soloDia(new Date()) : desdeIso(apps.inicioPlan)
        let dias = Math.floor((soloDia(new Date()) - ini) / 86400000)
        let semana = Math.max(1, Math.floor(dias / 7) + 1)
        let mes = Math.min(3, Math.floor((semana - 1) / 4) + 1)
        return { semana: semana, mes: mes, terminado: semana > 12 }
    }
    function textoPlanCorto() {
        let e = estadoPlan()
        return e.terminado ? 'Plan completo · mes 3' : 'Semana ' + e.semana + ' de 12 · mes ' + e.mes
    }
    function textoPlan() {
        let e = estadoPlan()
        let rh = rutinaDeHoy()
        let t = e.terminado ? 'Ya completaste las 12 semanas del plan. Seguís con las rutinas del mes 3; si querés, podés empezar el plan de nuevo desde Ayuda.'
                            : 'Estás en la semana ' + e.semana + ' de 12, mes ' + e.mes + ' del plan.'
        if (rh) t += ' Hoy te toca: ' + rh.nombre + '.'
        return t
    }
    function rutinaDeHoy() {
        let mes = estadoPlan().mes
        let delMes = listaRutinas.filter(function (x) { return x.datos.mes === mes && ['A', 'B', 'C'].indexOf(x.datos.tipo) >= 0 })
        delMes.sort(function (a, b) { return a.datos.tipo < b.datos.tipo ? -1 : 1 })
        if (delMes.length === 0) return null
        let idx = 0
        for (let i = 0; i < delMes.length; i++) if (delMes[i].archivo === apps.ultimaRutina) idx = (i + 1) % delMes.length
        return delMes[idx]
    }

    function cargarRutinas() {
        let l = []
        let archivos = []
        try { archivos = unik.getFileList('./rutinas', ['*.json']) } catch (e) { archivos = [] }
        for (let i = 0; i < archivos.length; i++) {
            let ruta = '' + archivos[i]
            let nom = ruta.split('/').pop()
            if (nom.toLowerCase().indexOf('paula_') !== 0) continue
            let dd = null
            try { dd = JSON.parse(unik.getFile(ruta)) } catch (e) { dd = null }
            if (!dd || !dd.ejercicios || dd.ejercicios.length === 0) continue
            l.push({ archivo: nom, num: parseInt(nom.slice(6)) || 0, nombre: dd.nombre || nom.replace('.json', ''),
                     descripcion: dd.descripcion || '', datos: dd })
        }
        l.sort(function (a, b) { return a.num - b.num })
        listaRutinas = l
    }

    // =====================================================================
    // Registro (SQLite)
    // =====================================================================
    function insertarRegistro(fecha, datos) {
        if (!sqlOpen) return false
        let json = JSON.stringify(datos).replace(/'/g, "''")
        return unik.sqlQuery("INSERT INTO registros (fecha, json) VALUES ('" + fecha + "', '" + json + "');")
    }
    function consultarDia(dt) {
        let res = []
        if (!sqlOpen) return res
        let filas = unik.getSqlData("SELECT id, json FROM registros WHERE fecha = '" + fechaClave(dt) + "' ORDER BY id;")
        for (let i = 0; i < filas.length; i++) {
            let j = null
            try { j = JSON.parse(filas[i].col[1]) } catch (e) { j = null }
            if (j) res.push({ id: filas[i].col[0], j: j })
        }
        return res
    }
    function cargarDia() {
        registrosDia = consultarDia(diaRegistro)
        lvRegistros.currentIndex = 0
    }
    function actividadPorId(id) {
        for (let i = 0; i < actividades.length; i++) if (actividades[i].id === id) return actividades[i]
        return null
    }
    function numeroTexto(n) { return ('' + Math.round(n * 10) / 10).replace('.', ',') }
    function textoRegistro(j) {
        if (j.tipo === 'rutina') {
            return 'Rutina: ' + j.nombre + '. ' + j.series + ' de ' + j.totalSeries + ' series' +
                   (j.minutos > 0 ? ', ' + j.minutos + ' minutos' : '')
        }
        let a = actividadPorId(j.actividad)
        if (!a) return '' + j.actividad
        return a.nombre + ': ' + numeroTexto(j.cantidad) + ' ' + a.unidad
    }
    function leerDia() {
        if (registrosDia.length === 0) { hablar(tituloDia(diaRegistro) + '. No hay actividades registradas.'); return }
        let t = tituloDia(diaRegistro) + '. ' + registrosDia.length + (registrosDia.length === 1 ? ' actividad: ' : ' actividades: ')
        t += registrosDia.map(function (x) { return textoRegistro(x.j) }).join('. ')
        hablar(t + '.')
    }
    function moverDia(n) {
        let dt = new Date(diaRegistro.getTime())
        dt.setDate(dt.getDate() + n)
        if (soloDia(dt) > soloDia(new Date())) { hablar('No se puede ir más allá de hoy.'); return }
        diaRegistro = dt
        cargarDia()
        hablar(tituloDia(dt) + '. ' + (registrosDia.length === 0 ? 'Sin actividades.' : registrosDia.length + (registrosDia.length === 1 ? ' actividad.' : ' actividades.')))
    }
    function pedirBorrar(i) {
        let x = registrosDia[i]
        if (!x) return
        confirmar('¿Borrar del registro: ' + textoRegistro(x.j) + '?', function () {
            unik.sqlQuery('DELETE FROM registros WHERE id = ' + parseInt(x.id) + ';')
            app.vista = 'registro'
            cargarDia()
            hablar('Borrado. ' + tituloDia(diaRegistro) + ', quedan ' + registrosDia.length + (registrosDia.length === 1 ? ' actividad.' : ' actividades.'))
        }, 'registro')
    }
    function confirmar(preg, accion, volverA) {
        pregunta = preg
        accionSi = accion
        vistaNo = volverA
        vista = 'confirmar'
        hablar(preg + d(' Arriba está el botón Sí y abajo el botón No.', ''))
    }

    function ultimoValor(id) {
        if (!sqlOpen) return null
        let filas = unik.getSqlData("SELECT json FROM registros WHERE json LIKE '%\"actividad\":\"" + id + "\"%' ORDER BY id DESC LIMIT 1;")
        if (filas.length === 0) return null
        try { return JSON.parse(filas[0].col[0]).cantidad } catch (e) { return null }
    }
    function primerValor(id) {
        if (!sqlOpen) return null
        let filas = unik.getSqlData("SELECT json, fecha FROM registros WHERE json LIKE '%\"actividad\":\"" + id + "\"%' ORDER BY id ASC LIMIT 1;")
        if (filas.length === 0) return null
        try { return { v: JSON.parse(filas[0].col[0]).cantidad, fecha: '' + filas[0].col[1] } } catch (e) { return null }
    }

    function elegirActividad(i) {
        actElegida = actividades[i]
        let u = (actElegida.id === 'peso' || actElegida.id === 'cintura') ? ultimoValor(actElegida.id) : null
        valor = u !== null && u !== undefined ? u : actElegida.def
        diasAtras = 0
        vista = 'cantidad'
        hablar(actElegida.nombre + '. ' + numeroTexto(valor) + ' ' + actElegida.unidad + '. ' +
               d('Usá los botones Menos y Más para cambiarlo, y después tocá dos veces Guardar, abajo a la izquierda.', ''))
    }
    function cambiarValor(n) {
        if (!actElegida) return
        let v = Math.round((valor + n * actElegida.paso) * 10) / 10
        v = Math.max(actElegida.min, Math.min(actElegida.max, v))
        valor = v
        hablar(numeroTexto(v) + ' ' + actElegida.unidad)
    }
    function guardarActividad() {
        if (!actElegida) return
        let dt = new Date()
        dt.setDate(dt.getDate() - diasAtras)
        let ok = insertarRegistro(fechaClave(dt), { tipo: 'manual', actividad: actElegida.id, cantidad: valor, unidad: actElegida.unidad, ms: Date.now() })
        if (ok) {
            vista = 'inicio'
            hablar('Guardado: ' + actElegida.nombre + ', ' + numeroTexto(valor) + ' ' + actElegida.unidad + ', ' +
                   ['hoy', 'ayer', 'anteayer'][diasAtras] + '. Volviste al inicio.')
        } else {
            hablar('No se pudo guardar. Probá de nuevo.')
        }
    }

    function resumenSemana() {
        let rutinas = 0, judoMin = 0, combates = 0, otrosMin = 0, rutinaMin = 0, diasActivos = 0
        let hoy = soloDia(new Date())
        for (let k = 0; k < 7; k++) {
            let dt = new Date(hoy.getTime())
            dt.setDate(dt.getDate() - k)
            let regs = consultarDia(dt)
            let activo = false
            for (let i = 0; i < regs.length; i++) {
                let j = regs[i].j
                if (j.tipo === 'rutina') { rutinas++; rutinaMin += (j.minutos || 0); activo = true }
                else if (j.actividad === 'judo_entrenamiento') { judoMin += j.cantidad; activo = true }
                else if (j.actividad === 'judo_competencia') { combates += j.cantidad; activo = true }
                else if (j.actividad !== 'peso' && j.actividad !== 'cintura') { otrosMin += j.cantidad; activo = true }
            }
            if (activo) diasActivos++
        }
        let t = 'En los últimos 7 días: '
        t += rutinas === 0 ? 'ninguna rutina' : (rutinas === 1 ? 'una rutina' : rutinas + ' rutinas')
        if (rutinaMin > 0) t += ' en ' + rutinaMin + ' minutos'
        t += '; ' + (judoMin > 0 ? judoMin + ' minutos de judo' : 'sin entrenamientos de judo registrados')
        if (combates > 0) t += ' y ' + combates + (combates === 1 ? ' combate' : ' combates')
        if (otrosMin > 0) t += '; ' + otrosMin + ' minutos de otras actividades'
        t += '. Te moviste ' + diasActivos + (diasActivos === 1 ? ' día' : ' días') + ' de 7. '
        let pu = ultimoValor('peso'), pp = primerValor('peso')
        if (pu !== null) {
            t += 'Tu último peso: ' + numeroTexto(pu) + ' kilos'
            if (pp && pp.v !== pu) t += ', ' + (pu < pp.v ? 'bajaste ' : 'subiste ') + numeroTexto(Math.abs(pu - pp.v)) + ' desde el ' + app.fechaCorta(pp.fecha)
            t += '. '
        }
        let cu = ultimoValor('cintura'), cp = primerValor('cintura')
        if (cu !== null) {
            t += 'Tu cintura: ' + numeroTexto(cu) + ' centímetros'
            if (cp && cp.v !== cu) t += ', ' + (cu < cp.v ? numeroTexto(cp.v - cu) + ' menos' : numeroTexto(cu - cp.v) + ' más') + ' que al principio'
            t += '. '
        }
        if (rutinas >= 3) t += '¡Excelente semana, Paula!'
        else if (rutinas > 0) t += 'Vas bien. La meta es tres rutinas por semana.'
        else t += 'La meta es tres rutinas por semana. ¡Vamos que se puede!'
        return t
    }

    // =====================================================================
    // Ayuda
    // =====================================================================
    property var temasAyuda: [
        { titulo: 'Cómo se usa la app',
          texto: 'Pasá un dedo por la pantalla y te digo qué hay debajo. Para activar un botón, tocá dos veces, sin apuro: si te cuesta, en Ayuda y ajustes podés poner el doble toque en lento o muy lento. ' +
                 'En las listas, deslizá con dos dedos hacia arriba o hacia abajo para ir de un elemento al otro, y tocá dos veces para elegir. ' +
                 'Con TalkBack prendido funciona igual. En la pantalla de inicio, el botón más grande, arriba, es Entrenar hoy. En todas las pantallas, abajo a la derecha está Atrás, para volver; en el inicio ese botón se llama Salir y cierra la aplicación.' },
        { titulo: 'Cómo es el plan de 3 meses',
          texto: 'Son 12 semanas. Cada mes tiene tres rutinas: la A, de piernas, glúteos y abdomen; la B, de hombros, espalda, postura y cuello; ' +
                 'y la C, de aire, resistencia, tobillos y equilibrio. Hacé las tres una vez por semana, en días distintos, si podés en días sin judo ' +
                 'o con varias horas de diferencia. Si un día querés sumar más, repetí la C. El botón Entrenar hoy elige solo la que te toca, ' +
                 'y cada mes las rutinas suben de nivel: el primero es de base y técnica, el segundo de fuerza con peso, y el tercero de potencia para la competencia.' },
        { titulo: 'Antes de cada entrenamiento de judo',
          texto: 'Hacé la rutina de movilidad y prevención, que está en Elegir otra rutina. Son unos 15 minutos que preparan tobillos, rodillas, caderas, hombros y cuello, ' +
                 'las articulaciones que más sufren en el judo.' },
        { titulo: 'Qué necesitás',
          texto: 'Una colchoneta o el tatami. Una silla firme, sin ruedas, apoyada contra la pared. Una pared libre. ' +
                 'Una banda elástica de resistencia mediana. Dos botellas de agua de un litro y medio, o dos pesas de 2 a 4 kilos. ' +
                 'Una toalla de mano. Y para el mes 3, un sillón o el borde firme de la cama. Tené todo cerca antes de empezar, siempre en el mismo lugar.' },
        { titulo: 'Cuidados para no lastimarte',
          texto: 'Un poco de ardor en el músculo es normal; dolor en una articulación, un dolor punzante, o un dolor que no se va, no. Si pasa, pausá, ' +
                 'saltá ese ejercicio y contáselo a tu entrenador o médico. En los ejercicios de cuello usá la mitad de tu fuerza y nunca hagas movimientos bruscos. ' +
                 'Si te mareás o te falta mucho el aire, bajá el ritmo. Si la profesora va muy rápido, poné la velocidad en lenta. Tomá agua antes, durante y después.' },
        { titulo: 'Para bajar la grasa del abdomen',
          texto: 'El entrenamiento ayuda mucho, pero lo que comés es la mitad del trabajo, así que conviene que te acompañe una nutricionista, sobre todo si competís por categoría de peso. ' +
                 'Dormir bien también ayuda. Registrá tu peso y la medida de tu cintura una vez por semana, el mismo día, a la mañana y en ayunas. ' +
                 'La cintura muestra mejor que el peso cómo baja la grasa del abdomen, porque el músculo que ganás también pesa.' },
        { titulo: 'El registro',
          texto: 'Las rutinas se anotan solas cuando tocás Terminar y guardar. En Registrar actividad anotás el judo, las competencias, caminatas, bicicleta, natación, tu peso y tu cintura. ' +
                 'En Mi registro escuchás lo de cada día y el resumen de la semana. Si te equivocaste, tocá dos veces la actividad en la lista para borrarla.' }
    ]

    // =====================================================================
    // Arranque
    // =====================================================================
    Item {
        id: itemSqlite
        Component.onCompleted: {
            try {
                unik.sqliteInit(unik.getPath(3) + '/paula-fitness.sqlite')
                let ok = unik.sqlQuery('CREATE TABLE IF NOT EXISTS registros (id INTEGER PRIMARY KEY AUTOINCREMENT, fecha TEXT NOT NULL, json TEXT NOT NULL)')
                app.sqlOpen = ok
            } catch (e) {
                app.sqlOpen = false
                console.log('paula-fitness: sqlite: ' + e)
            }
        }
    }

    Timer {
        id: tSaludo
        interval: 1200
        onTriggered: {
            let t = 'Hola, Paula. Paula Fitness. ' + app.textoPlan()
            if (apps.vozDetallada) t += ' Pasá un dedo por la pantalla para escuchar los botones y tocá dos veces para activar. El botón grande, arriba, es Entrenar hoy.'
            app.hablar(t)
        }
    }

    Component.onCompleted: {
        if (apps.inicioPlan === '') apps.inicioPlan = fechaIso(new Date())
        cargarRutinas()
        tSaludo.start()
    }

    // Teclado (computadora o teclado bluetooth)
    Shortcut { sequence: 'Esc'; onActivated: app.atras() }
    Shortcut { sequence: 'Space'; enabled: app.vista === 'clase'; onActivated: clase.play() }
}
