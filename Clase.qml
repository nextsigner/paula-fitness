import QtQuick
import QtQuick.Layouts
import QtCore

// La profesora de gimnasia de Paula: dicta la rutina con texto a voz (TTS),
// igual que las rutinas de movete. Pensada para usarse sin mirar:
//   - Todo lo que pasa se dice en voz alta (ejercicio, cómo se hace, conteo, descansos).
//   - Arriba, el botón más grande: Empezar / Pausa / Seguir.
//   - Los ejercicios de un solo lado ("lados") se hacen primero de un lado y después del otro.
// Al tocar "Terminar y guardar" se registra la rutina en el día de hoy.
Item {
    id: r

    property string usuario: app.usuario

    // ---------- Rutina elegida ----------
    property string archivo: ''
    property string nombreRutina: ''
    property var datosRutina: ({})
    property var rutina: []
    property int segDescanso: 30
    property var listaSeries: armarLista(rutina)
    property int totalSeries: listaSeries.length
    property var hechasFlags: []
    property int hechas: contarHechas(hechasFlags)
    property int serieActual: -1
    property int serieGuardada: 0
    property int porcentaje: totalSeries > 0 ? Math.round(100 * hechas / totalSeries) : 0
    property double msInicio: 0

    // ---------- Velocidad ----------
    property var nombresVel: ['lenta', 'normal', 'rápida']
    property var factoresVel: [1.4, 1.0, 0.75]
    property var ratesVel: [-0.2, 0.0, 0.2]
    property int velocidad: cfg.velocidad
    onVelocidadChanged: {
        if (tts) { try { tts.rate = ratesVel[velocidad] } catch (e) { } }
        cfg.velocidad = velocidad
    }

    Settings {
        id: cfg
        category: 'paula_fitness_clase'
        property string datos: '{}'     // progreso guardado por rutina
        property int velocidad: 1
    }

    // ---------- Estado ----------
    property var pasos: []
    property int pasoActual: -1
    property bool enMarcha: false
    property bool pausado: false
    property string titulo: ''
    property string mensaje: ''

    // ---------- Voz de la profesora ----------
    property var tts: null
    property string pendiente: ''
    property bool esperandoVoz: false
    property bool vozEmpezo: false

    property var controles: [pantalla, bPlay, bAnterior, bSiguiente, bRepetir, bVelocidad, bTerminar, bSalir]

    // =====================================================================
    // Abrir / salir
    // =====================================================================
    function abrir(item) {
        if (!tts) crearTts()
        detener()
        archivo = item.archivo
        nombreRutina = item.nombre
        datosRutina = item.datos
        segDescanso = item.datos.segDescanso > 0 ? item.datos.segDescanso : 30
        rutina = item.datos.ejercicios
        let d = leerDatos()[archivo] || {}
        let f = []
        for (let i = 0; i < totalSeries; i++) f.push(false)
        if (d.hechas) for (let j = 0; j < d.hechas.length; j++) if (d.hechas[j] < totalSeries) f[d.hechas[j]] = true
        hechasFlags = f
        serieGuardada = (d.serie > 0 && d.serie < totalSeries) ? d.serie : 0
        msInicio = d.msInicio > 0 && (Date.now() - d.msInicio) < 6 * 3600000 ? d.msInicio : 0
        serieActual = -1
        titulo = nombreRutina
        let dur = duracionMinutos()
        if (serieGuardada > 0 || contarHechas(f) > 0) {
            mensaje = 'La última vez quedaste en ' + listaSeries[serieGuardada].etiqueta +
                    '. Tocá dos veces Empezar, arriba, para seguir desde ahí.'
        } else {
            mensaje = item.descripcion + ' Son ' + rutina.length + ' ejercicios y dura más o menos ' + dur +
                    ' minutos. Tocá dos veces el botón Empezar, que ocupa la parte de arriba de la pantalla.'
        }
        app.vista = 'clase'
        hablar(titulo + '. ' + mensaje)
    }

    function salir() {
        detener()
        serieActual = -1
        guardar()
        app.vista = 'inicio'
        let t = hechas > 0 ? 'Saliste de la rutina. Tu avance queda guardado para la próxima vez.' : 'Saliste de la rutina.'
        hablar(t)
    }

    // =====================================================================
    // Datos
    // =====================================================================
    function leerDatos() { try { return JSON.parse(cfg.datos) } catch (e) { return {} } }
    function guardar() {
        if (archivo === '') return
        let d = leerDatos()
        let idx = []
        for (let i = 0; i < hechasFlags.length; i++) if (hechasFlags[i]) idx.push(i)
        d[archivo] = { serie: serieGuardada, hechas: idx, msInicio: msInicio }
        cfg.datos = JSON.stringify(d)
    }

    function armarLista(rr) {
        let l = []
        if (!rr) return l
        for (let i = 0; i < rr.length; i++) {
            for (let s = 1; s <= rr[i].series; s++) {
                let nom = rr[i].nombre.charAt(0).toUpperCase() + rr[i].nombre.slice(1)
                l.push({ ej: i, s: s, n: rr[i].series, etiqueta: nom + ', serie ' + s + ' de ' + rr[i].series })
            }
        }
        return l
    }
    function contarHechas(f) { let c = 0; for (let i = 0; i < f.length; i++) if (f[i]) c++; return c }
    function marcarHecha(k) { let f = hechasFlags.slice(); f[k] = true; hechasFlags = f }
    function primeraSerieDe(e) {
        for (let k = 0; k < listaSeries.length; k++) if (listaSeries[k].ej === e) return k
        return 0
    }
    function ejercicioActual() {
        let k = serieActual >= 0 ? serieActual : serieGuardada
        return (k >= 0 && k < listaSeries.length) ? listaSeries[k].ej : 0
    }
    function ladosDe(ej) {
        if (!ej.lados) return ['']
        if (Array.isArray(ej.lados)) return ej.lados
        return ['lado derecho', 'lado izquierdo']
    }
    function descansoDe(ej) { return ej.descanso > 0 ? ej.descanso : segDescanso }
    function duracionMinutos() {
        let s = 0
        for (let i = 0; i < rutina.length; i++) {
            let ej = rutina[i]
            let nl = ladosDe(ej).length
            let t = ej.unidad === 'segundos' ? ej.reps : ej.reps * (ej.segRep > 0 ? ej.segRep : 3)
            s += ej.series * nl * t + (ej.series - 1) * descansoDe(ej) + 40 + (nl > 1 ? ej.series * 6 : 0)
        }
        return Math.max(1, Math.round(s / 60))
    }

    // =====================================================================
    // Voz
    // =====================================================================
    function crearTts() {
        try {
            tts = Qt.createQmlObject('import QtTextToSpeech; TextToSpeech { }', r, 'tts')
            try { tts.locale = Qt.locale('es_AR') } catch (e) { }
            try { tts.rate = ratesVel[velocidad] } catch (e) { }
            tts.stateChanged.connect(alCambiarVoz)
        } catch (e) {
            tts = null
            console.log('paula-fitness: falta Qt TextToSpeech: ' + e)
        }
    }

    // Estados de TextToSpeech: 0 Ready, 1 Speaking, 2 Paused, 3 Error, 4 Synthesizing
    function alCambiarVoz() {
        if (!tts) return
        if (tts.state === 0 && pendiente !== '') {
            let t = pendiente
            pendiente = ''
            vozEmpezo = false
            tts.say(t)
            return
        }
        if (tts.state === 1) vozEmpezo = true
        if (tts.state === 0 && esperandoVoz && vozEmpezo) {
            esperandoVoz = false
            programarSiguiente()
        }
        if (tts.state === 3 && esperandoVoz) {
            esperandoVoz = false
            timerVoz.stop()
            tmr.interval = estimarMs(pasos[pasoActual].decir) + esperaDe(pasos[pasoActual])
            tmr.start()
        }
    }

    function estimarMs(t) { return Math.max(800, t.length * 70 * factoresVel[velocidad]) }
    function esperaDe(p) { return p.fijo ? p.espera : Math.round(p.espera * factoresVel[velocidad]) }

    // Habla sin avanzar la rutina
    function hablar(t) {
        if (!tts) { app.hablar(t); return }
        app.mostrarDicho(t)
        if (tts.state === 0 || tts.state === 1) { vozEmpezo = false; tts.say(t) }
        else pendiente = t
    }

    // Dice un paso y, al terminar de hablar, programa el siguiente
    function decir(t) {
        app.mostrarDicho(t)
        esperandoVoz = true
        vozEmpezo = false
        if (!tts || tts.state === 3) {
            if (!tts) app.hablar(t)
            esperandoVoz = false
            tmr.interval = estimarMs(t) + esperaDe(pasos[pasoActual])
            tmr.start()
            return
        }
        if (tts.state === 0) tts.say(t)
        else pendiente = t
        timerVoz.interval = estimarMs(t) * 3 + 5000
        timerVoz.restart()
    }

    function programarSiguiente() {
        timerVoz.stop()
        if (!enMarcha || pausado) return
        tmr.interval = Math.max(1, esperaDe(pasos[pasoActual]))
        tmr.start()
    }

    // ej: "Son tres series de 12, primero lado derecho y después lado izquierdo."
    function cantidadEj(ej) {
        let l = ladosDe(ej)
        return (ej.series === 1 ? 'Es una serie de ' : 'Son ' + numero(ej.series) + ' series de ') + ej.reps +
               (ej.unidad === 'segundos' ? ' segundos' : '') +
               (l.length > 1 ? ', primero ' + l[0] + ' y después ' + l[1] : '') + '.'
    }
    function numero(n) {
        return ['cero', 'una', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve', 'diez'][n] || ('' + n)
    }
    function descEj(ej, series) {
        let s = series === undefined ? ej.series : series
        return (s === 1 ? 'una serie de ' : numero(s) + ' series de ') + ej.reps +
               (ej.unidad === 'segundos' ? ' segundos de ' : ' ') + ej.nombre
    }

    // =====================================================================
    // Armado de los pasos
    // =====================================================================
    function armarPasos(desde, comienzo) {
        let p = []
        function add(o) { p.push(o) }
        let rr = rutina
        let L = listaSeries

        if (comienzo) {
            add({ decir: 'Preparada', espera: 900, titulo: 'Preparada...' })
            add({ decir: 'Lista', espera: 900, titulo: 'Lista...' })
            add({ decir: '¡Ya!', espera: 1200, titulo: '¡Ya!' })
            add({ decir: 'Vamos, ' + usuario + '. Hoy hacemos ' + nombreRutina + '. Son ' + rr.length +
                         ' ejercicios. Antes de cada uno te explico cómo se hace, y después te voy contando. ' +
                         'Si necesitás parar, tocá dos veces la parte de arriba de la pantalla. ¡Empecemos!',
                  espera: 1500, titulo: 'Rutina de hoy', fijo: true })
        } else {
            add({ decir: 'Vamos a ' + L[desde].etiqueta + '.', espera: 800, titulo: 'Retomamos', fijo: true })
        }

        let ordinales = ['Primer', 'Segundo', 'Tercer', 'Cuarto', 'Quinto', 'Sexto', 'Séptimo', 'Octavo',
                         'Noveno', 'Décimo', 'Undécimo', 'Duodécimo', 'Decimotercer', 'Decimocuarto']
        for (let k = desde; k < L.length; k++) {
            let it = L[k]
            let ej = rr[it.ej]
            let nom = ej.nombre.charAt(0).toUpperCase() + ej.nombre.slice(1)
            let lados = ladosDe(ej)
            let desc = descansoDe(ej)

            // Presentación del ejercicio
            if (it.s === 1 || k === desde) {
                let ultimo = it.ej === rr.length - 1
                let intro = (ultimo ? 'Último ejercicio: ' : (ordinales[it.ej] || 'Siguiente') + ' ejercicio: ') +
                        ej.nombre + '. ' + cantidadEj(ej) + ' ' + (ej.explicacion || '')
                let prep = (ej.prep > 0 ? ej.prep : 6) * 1000
                add({ decir: intro, espera: prep, titulo: nom, fijo: true })
                if (prep >= 6000) add({ decir: 'Tres, dos, uno.', espera: 300, titulo: nom, fijo: true })
            }

            let porTiempo = ej.unidad === 'segundos'
            let paso = porTiempo ? (ej.reps % 5 === 0 ? 5 : 1) : 1
            let segRep = ej.segRep > 0 ? ej.segRep : 3
            let tit = it.etiqueta

            for (let li = 0; li < lados.length; li++) {
                let lado = lados[li]
                let titL = tit + (lado !== '' ? '\n' + lado : '')
                if (li === 0) {
                    let ini = { decir: 'Serie ' + it.s + ' de ' + it.n + (lado !== '' ? ', ' + lado : '') + '. ¡Ya!',
                                espera: 600, titulo: titL, inicioSerie: k, fijo: true }
                    if (porTiempo) ini.espera = Math.max(300, paso * 1000 - 900)
                    add(ini)
                } else {
                    add({ decir: 'Cambiamos: ' + lado + '. Acomodate.', espera: 3500, titulo: titL, fijo: true })
                    let ya = { decir: '¡Ya!', espera: 500, titulo: titL, fijo: true }
                    if (porTiempo) ya.espera = Math.max(300, paso * 1000 - 500)
                    add(ya)
                }
                for (let rep = paso; rep <= ej.reps; rep += paso) {
                    let txt = '' + rep
                    let o = porTiempo
                        ? { espera: Math.max(300, paso * 1000 - 700), fijo: true, titulo: titL + '\n' + rep + ' de ' + ej.reps + ' segundos' }
                        : { espera: Math.max(300, segRep * 1000 - 700), titulo: titL + '\n' + rep + ' de ' + ej.reps }
                    if (!porTiempo && rep === ej.reps - 2 && ej.reps >= 6) txt = rep + ', ¡faltan dos!'
                    if (porTiempo && ej.reps - rep === 10 && ej.reps >= 30) txt = rep + ', ¡quedan diez!'
                    if (rep === ej.reps) {
                        o.espera = 700
                        o.fijo = true
                        if (li < lados.length - 1) {
                            txt = porTiempo ? '¡Tiempo!' : rep + '. Bien.'
                        } else {
                            let pct = Math.round(100 * (k + 1) / L.length)
                            txt = (porTiempo ? '¡Tiempo! ' : rep + '. ') + '¡Muy bien! Serie terminada. ' +
                                  (k + 1 < L.length ? 'Llevamos el ' + pct + ' por ciento.' : '¡Completaste el cien por ciento!')
                            o.finSerie = k
                        }
                    }
                    o.decir = txt
                    add(o)
                }
            }

            // Descanso
            if (k + 1 < L.length) {
                let sig = L[k + 1]
                if (sig.ej !== it.ej) {
                    // Cambia de ejercicio: el descanso es mientras se explica el próximo
                    add({ decir: 'Descansá y tomá aire. Ahora te cuento el próximo ejercicio.', espera: 1500,
                          titulo: 'Descanso', fijo: true })
                } else if (desc >= 20) {
                    add({ decir: 'Descansamos ' + desc + ' segundos. Después, serie ' + sig.s + ' de ' + sig.n + '.',
                          espera: Math.max(1000, (desc - 13) * 1000), titulo: 'Descanso', fijo: true })
                    add({ decir: 'Quedan diez segundos. Preparate.', espera: 6000, titulo: 'Descanso\nquedan 10 segundos', fijo: true })
                    add({ decir: 'Tres', espera: 600, titulo: 'Descanso\n3', fijo: true })
                    add({ decir: 'Dos', espera: 600, titulo: 'Descanso\n2', fijo: true })
                    add({ decir: 'Uno', espera: 600, titulo: 'Descanso\n1', fijo: true })
                } else {
                    add({ decir: 'Descansamos ' + desc + ' segundos.', espera: Math.max(1000, (desc - 4) * 1000),
                          titulo: 'Descanso', fijo: true })
                    add({ decir: 'Preparate.', espera: 1000, titulo: 'Descanso', fijo: true })
                }
            }
        }
        add({ decir: '¡Terminamos, ' + usuario + '! Excelente trabajo. Tomá agua y caminá un poco para aflojar. ' +
                     'Para guardar la rutina en tu registro, tocá dos veces el botón Terminar y guardar, abajo a la izquierda.',
              espera: 500, titulo: '¡Terminamos!', fijo: true })
        return p
    }

    // =====================================================================
    // Control
    // =====================================================================
    function arrancarEn(k, comienzo) {
        tmr.stop(); timerVoz.stop()
        pendiente = ''; esperandoVoz = false
        if (tts) tts.stop()
        if (msInicio === 0) msInicio = Date.now()
        pasos = armarPasos(k, comienzo)
        pasoActual = -1
        serieActual = k
        serieGuardada = k
        guardar()
        enMarcha = true
        pausado = false
        siguiente('')
    }

    function play() {
        if (!enMarcha) {
            arrancarEn(serieGuardada, serieGuardada === 0 && hechas === 0)
        } else if (pausado) {
            pausado = false
            pasoActual--
            siguiente('Seguimos. ')
        } else {
            pausar('Pausa. Cuando quieras seguir, tocá dos veces el mismo botón de arriba.')
        }
    }
    function pausar(t) {
        pausado = true
        tmr.stop(); timerVoz.stop()
        pendiente = ''; esperandoVoz = false
        guardar()
        mensaje = t
        hablar(t)
    }

    function irAEjercicio(e) {
        if (e < 0) { hablar('Ya estás en el primer ejercicio.'); return }
        if (e >= rutina.length) { hablar('Ya estás en el último ejercicio.'); return }
        let k = primeraSerieDe(e)
        if (enMarcha) {
            arrancarEn(k, false)
        } else {
            serieGuardada = k
            serieActual = -1
            guardar()
            titulo = listaSeries[k].etiqueta
            mensaje = 'Vamos a empezar por: ' + rutina[e].nombre + '. Tocá dos veces Empezar, arriba.'
            hablar('Ejercicio ' + (e + 1) + ' de ' + rutina.length + ': ' + rutina[e].nombre + '.')
        }
    }

    function repetir() {
        let ej = rutina[ejercicioActual()]
        if (!ej) return
        if (enMarcha && !pausado) {
            pausado = true
            tmr.stop(); timerVoz.stop()
            pendiente = ''; esperandoVoz = false
            guardar()
        }
        mensaje = ej.explicacion
        hablar((enMarcha ? 'Pausé para repetirte la explicación. ' : '') + ej.nombre + '. ' + cantidadEj(ej) + ' ' + ej.explicacion +
               (enMarcha ? ' Cuando estés lista, tocá dos veces Seguir, arriba.' : ''))
    }

    function cambiarVelocidad() {
        velocidad = (velocidad + 1) % 3
        hablar('Velocidad ' + nombresVel[velocidad] + '.')
    }

    function detener() {
        enMarcha = false
        pausado = false
        tmr.stop(); timerVoz.stop()
        pendiente = ''; esperandoVoz = false
        if (tts) tts.stop()
    }

    function siguiente(prefijo) {
        if (!enMarcha || pausado) return
        pasoActual++
        if (pasoActual >= pasos.length) {
            enMarcha = false
            serieActual = -1
            serieGuardada = 0
            guardar()
            mensaje = 'Rutina completa. Tocá dos veces Terminar y guardar, abajo a la izquierda.'
            return
        }
        let p = pasos[pasoActual]
        if (p.inicioSerie !== undefined) {
            serieActual = p.inicioSerie
            serieGuardada = p.inicioSerie
            guardar()
        }
        if (p.finSerie !== undefined) {
            marcarHecha(p.finSerie)
            serieGuardada = p.finSerie + 1 < totalSeries ? p.finSerie + 1 : 0
            guardar()
        }
        titulo = p.titulo
        mensaje = p.decir
        decir((prefijo || '') + p.decir)
    }

    // Registra la rutina en el día de hoy
    function terminar() {
        detener()
        serieActual = -1
        if (hechas === 0) {
            titulo = nombreRutina
            mensaje = 'Todavía no completaste ninguna serie, así que no hay nada para guardar.'
            hablar(mensaje)
            return
        }
        let minutos = msInicio > 0 ? Math.max(1, Math.round((Date.now() - msInicio) / 60000)) : 0
        let ok = app.insertarRegistro(app.fechaClave(new Date()), {
                     tipo: 'rutina', actividad: 'rutina', nombre: nombreRutina,
                     archivo: archivo.replace('.json', ''), mes: datosRutina.mes || 0, letra: datosRutina.tipo || '',
                     series: hechas, totalSeries: totalSeries, minutos: minutos, ms: Date.now() })
        if (!ok) {
            mensaje = 'No se pudo guardar en el registro. Tu avance sigue guardado.'
            hablar(mensaje)
            return
        }
        if (datosRutina.tipo && datosRutina.tipo !== 'M') apps.ultimaRutina = archivo
        let f = []
        for (let j = 0; j < totalSeries; j++) f.push(false)
        let h = hechas, t = totalSeries
        hechasFlags = f
        serieGuardada = 0
        msInicio = 0
        guardar()
        titulo = 'Guardado'
        mensaje = 'Quedó guardado en tu registro de hoy: ' + nombreRutina + ', ' + h + ' de ' + t + ' series' +
                (minutos > 0 ? ', en ' + minutos + ' minutos' : '') + '. ¡Muy bien, ' + usuario + '! ' +
                'Para volver al inicio, tocá dos veces Salir, abajo a la derecha.'
        hablar(mensaje)
    }

    Timer { id: tmr; repeat: false; onTriggered: r.siguiente('') }
    Timer {
        id: timerVoz
        repeat: false
        onTriggered: {
            if (r.esperandoVoz) {
                r.esperandoVoz = false
                r.pendiente = ''
                r.programarSiguiente()
            }
        }
    }

    // =====================================================================
    // Pantalla: todo grande, de arriba a abajo
    // =====================================================================
    ColumnLayout {
        anchors.fill: parent
        spacing: app.fs * 0.3

        // Lo que se está diciendo
        Boton {
            id: pantalla
            tipo: ''
            Layout.fillWidth: true
            Layout.preferredHeight: r.height * 0.24
            tam: app.fs * 1.1
            texto: r.titulo + '\n' + r.porcentaje + '%'
            alinear: Text.AlignHCenter
            ayuda: 'Tocá dos veces para escuchar en qué parte de la rutina estás'
            onActivado: {
                let ej = r.rutina[r.ejercicioActual()]
                app.hablar('Ejercicio ' + (r.ejercicioActual() + 1) + ' de ' + r.rutina.length + ': ' + (ej ? ej.nombre : '') +
                           '. Llevás ' + r.hechas + ' de ' + r.totalSeries + ' series, el ' + r.porcentaje + ' por ciento.')
            }
        }
        Boton {
            id: bPlay
            Layout.fillWidth: true
            Layout.preferredHeight: r.height * 0.28
            tam: app.fs * 2
            texto: !r.enMarcha ? 'Empezar' : (r.pausado ? 'Seguir' : 'Pausa')
            marcado: r.enMarcha && !r.pausado
            ayuda: !r.enMarcha ? 'Arranca la rutina con la profesora' : (r.pausado ? 'Sigue la rutina donde quedó' : 'Pausa la rutina')
            onActivado: r.play()
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: r.height * 0.13
            spacing: app.fs * 0.3
            Boton {
                id: bAnterior
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                texto: 'Ejercicio anterior'
                onActivado: r.irAEjercicio(r.ejercicioActual() - 1)
            }
            Boton {
                id: bSiguiente
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                texto: 'Ejercicio siguiente'
                ayuda: 'Saltea el ejercicio actual'
                onActivado: r.irAEjercicio(r.ejercicioActual() + 1)
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: r.height * 0.13
            spacing: app.fs * 0.3
            Boton {
                id: bRepetir
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                texto: 'Repetir explicación'
                ayuda: 'Pausa y vuelve a explicar el ejercicio'
                onActivado: r.repetir()
            }
            Boton {
                id: bVelocidad
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                texto: 'Velocidad ' + r.nombresVel[r.velocidad]
                ayuda: 'Tocá dos veces para cambiarla'
                onActivado: r.cambiarVelocidad()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: r.height * 0.13
            spacing: app.fs * 0.3
            Boton {
                id: bTerminar
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                texto: 'Terminar y guardar'
                ayuda: 'Guarda en tu registro las series que hiciste'
                onActivado: r.terminar()
            }
            Boton {
                id: bSalir
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                texto: 'Salir'
                ayuda: 'Vuelve al inicio. Tu avance queda guardado'
                onActivado: r.salir()
            }
        }
    }
}
