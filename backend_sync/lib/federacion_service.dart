import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html_parser;

class Competicion {
  final String nombre;
  final String url;
  final String fechas;

  Competicion({required this.nombre, required this.url, required this.fechas});

  String get temporadaActual {
    final ahora = DateTime.now();
    final inicio = ahora.month >= 10 ? ahora.year : ahora.year - 1;

    return '$inicio/${inicio + 1}';
  }

  bool get esEscolar => nombre.toLowerCase().contains('escolar');

  bool get esHistorica => !nombre.contains(temporadaActual);
}

class GrupoCompeticion {
  final String nombre;
  final String valor;

  const GrupoCompeticion({required this.nombre, required this.valor});
}

class JornadaCalendario {
  final String valor;
  final String nombre;

  const JornadaCalendario({required this.valor, required this.nombre});
}

class PartidoCalendario {
  final String local;
  final String visitante;
  final String jornada;
  final String fecha;
  final String hora;
  final String sede;
  final String tandas;
  final String resultado;
  final String detalle;
  final String urlAlineaciones;
  final String urlResultado;
  final bool resultadoProvisional;
  final bool resultadoValidado;

  const PartidoCalendario({
    required this.local,
    required this.visitante,
    required this.jornada,
    required this.fecha,
    required this.hora,
    required this.sede,
    required this.tandas,
    required this.resultado,
    required this.detalle,
    this.urlAlineaciones = '',
    this.urlResultado = '',
    this.resultadoProvisional = false,
    this.resultadoValidado = false,
  });
}

class DatosCalendario {
  final List<JornadaCalendario> jornadas;
  final List<PartidoCalendario> partidos;

  const DatosCalendario({required this.jornadas, required this.partidos});
}

class EquipoClasificacion {
  final String nombre;
  final int posicion;
  final int enfrentamientosDisputados;
  final int puntosGanados;
  final int partidosDisputados;
  final int partidosGanados;
  final int setsFavor;
  final int setsContra;
  final int juegosFavor;
  final int juegosContra;

  const EquipoClasificacion({
    required this.nombre,
    required this.posicion,
    required this.enfrentamientosDisputados,
    required this.puntosGanados,
    required this.partidosDisputados,
    required this.partidosGanados,
    required this.setsFavor,
    required this.setsContra,
    required this.juegosFavor,
    required this.juegosContra,
  });

  int get averageSets => setsFavor - setsContra;
  int get averageJuegos => juegosFavor - juegosContra;

  factory EquipoClasificacion.provisional(String nombre, int posicion) {
    return EquipoClasificacion(
      nombre: nombre,
      posicion: posicion,
      enfrentamientosDisputados: 0,
      puntosGanados: 0,
      partidosDisputados: 0,
      partidosGanados: 0,
      setsFavor: 0,
      setsContra: 0,
      juegosFavor: 0,
      juegosContra: 0,
    );
  }
}

class EquipoClasificacionEnGrupo {
  final GrupoCompeticion grupo;
  final EquipoClasificacion equipo;
  final int enfrentamientosGanados;

  const EquipoClasificacionEnGrupo({
    required this.grupo,
    required this.equipo,
    required this.enfrentamientosGanados,
  });
}

class JugadorPlantilla {
  final int posicion;
  final String nombre;
  final String apellido1;
  final String apellido2;
  final int puntosFederacion;
  final String categoriaEdad;

  const JugadorPlantilla({
    required this.posicion,
    required this.nombre,
    required this.apellido1,
    required this.apellido2,
    required this.puntosFederacion,
    this.categoriaEdad = 'ABS',
  });

  String get nombreVisible {
    final inicial = apellido2.trim().isEmpty
        ? ''
        : ' ${apellido2.trim()[0].toUpperCase()}.';
    return '${_capitalizar(nombre)} ${_capitalizar(apellido1)}$inicial'.trim();
  }

  static String _capitalizar(String texto) {
    final limpio = texto.trim().toLowerCase();
    if (limpio.isEmpty) return '';
    return limpio
        .split(RegExp(r'\s+'))
        .map(
          (parte) => parte.isEmpty
              ? parte
              : '${parte[0].toUpperCase()}${parte.substring(1)}',
        )
        .join(' ');
  }
}

class DatosFichaPartidoFederativo {
  final List<PartidoIndividualFederativo> partidosIndividuales;
  final String local;
  final String visitante;
  final String jornada;
  final String fecha;
  final String hora;
  final String sede;
  final String tandas;
  final String resultadoGlobal;
  final bool resultadoValidado;
  final String estadoPublicado;

  const DatosFichaPartidoFederativo({
    required this.partidosIndividuales,
    required this.local,
    required this.visitante,
    required this.jornada,
    required this.fecha,
    required this.hora,
    required this.sede,
    required this.tandas,
    required this.resultadoGlobal,
    required this.resultadoValidado,
    required this.estadoPublicado,
  });
}


class CategoriaJugadorFederativa {
  final String licencia;
  final String nombre;
  final String categoria;
  final String equipo;
  const CategoriaJugadorFederativa({required this.licencia, required this.nombre, required this.categoria, this.equipo = ''});
}

class FilaRankingJugador {
  final int posicion;
  final String nombre;
  final int puntos;
  final String urlFicha;
  const FilaRankingJugador({
    required this.posicion,
    required this.nombre,
    required this.puntos,
    this.urlFicha = '',
  });
}

class FilaHistoricoLigaJugador {
  final String fecha;
  final String jornada;
  final String equipoRival;
  final List<String> pareja;
  final String rivales;
  final String resultado;
  final String categoria;
  final bool? gana;
  final bool resultadoValido;
  final int setsFavor;
  final int setsContra;
  final int juegosFavor;
  final int juegosContra;

  const FilaHistoricoLigaJugador({
    this.fecha = '',
    this.jornada = '',
    this.equipoRival = '',
    this.pareja = const [],
    this.rivales = '',
    this.resultado = '',
    this.categoria = '',
    this.gana,
    this.resultadoValido = false,
    this.setsFavor = 0,
    this.setsContra = 0,
    this.juegosFavor = 0,
    this.juegosContra = 0,
  });
}

class DatosRankingLigaJugador {
  final int posicion;
  final int puntos;
  final int variacionTemporada;
  final String equipoFederacion;
  final List<FilaHistoricoLigaJugador> historico;
  /// URL oficial de la ficha individual; permite generar la misma clave
  /// estable que utiliza Flutter para consultar player_history en Cloudflare.
  final String urlFicha;

  const DatosRankingLigaJugador({
    required this.posicion,
    required this.puntos,
    required this.variacionTemporada,
    this.equipoFederacion = '',
    this.historico = const [],
    this.urlFicha = '',
  });
}

class _FederationRequestLimiter {
  _FederationRequestLimiter(this.limit);

  final int limit;
  int _active = 0;
  final Queue<Completer<void>> _waiting = Queue<Completer<void>>();

  Future<T> run<T>(Future<T> Function() action) async {
    if (_active >= limit) {
      final waiter = Completer<void>();
      _waiting.addLast(waiter);
      await waiter.future;
    } else {
      _active++;
    }

    try {
      return await action();
    } finally {
      if (_waiting.isNotEmpty) {
        _waiting.removeFirst().complete();
      } else {
        _active--;
      }
    }
  }
}

class FederacionService {
  static const String _url = 'https://www.federacioncantabradepadel.com/Ligas';
  static const String _dominioCalendario = 'www.federacioncantabradepadel.com';

  // Extractor autónomo para GitHub Actions: no utiliza SQLite ni Flutter.
  static final http.Client _cliente = http.Client();

  /// Cierra el cliente HTTP compartido al terminar el proceso de sincronización.
  void cerrarCliente() => _cliente.close();
  // Límite GLOBAL experimental: máximo 9 peticiones HTTP simultáneas a la Federación.
  // Se aumenta de 3 a 9 para medir el rendimiento sin lanzar peticiones ilimitadas.
  static final _FederationRequestLimiter _limiterFederacion =
      _FederationRequestLimiter(9);

  // Comparte la descarga del mismo histórico cuando un jugador aparece en
  // varios grupos o cuando hay homónimos que requieren comprobar el equipo.
  final Map<String, Future<({
    int variacion,
    String equipo,
    int filas,
    List<FilaHistoricoLigaJugador> historico,
  })>> _historicosLigaEnCurso = {};

  Future<({
    int variacion,
    String equipo,
    int filas,
    List<FilaHistoricoLigaJugador> historico,
  })> _leerHistorialLigaJugadorCompartido(String url) {
    final clave = url.trim();
    return _historicosLigaEnCurso.putIfAbsent(
      clave,
      () => _leerHistorialLigaJugador(clave),
    );
  }

  // Evita duplicar consultas simultáneas para la misma licencia o jugador.
  static final Map<String, Future<CategoriaJugadorFederativa?>> _categoriasEnCurso = {};

  Future<String> _obtenerHtml(
    Uri uri, {
    Duration cacheDuracion = const Duration(minutes: 2),
  }) async {
    final respuesta = await _limiterFederacion.run(() => _cliente.get(
      uri,
      headers: const {'User-Agent': 'Mozilla/5.0 (compatible; PadelCantabriaSync/1.0)'},
    ).timeout(const Duration(seconds: 35)));
    if (respuesta.statusCode != 200) {
      throw Exception('Error HTTP ${respuesta.statusCode} al consultar ${uri.path}');
    }
    return latin1.decode(respuesta.bodyBytes, allowInvalid: true);
  }

  static const String _urlRankings = 'https://www.federacioncantabradepadel.com/Rankings';
  static const String _urlCategorias = 'https://www.federacioncantabradepadel.com/Asignacion-Categorias';

  String _normalizarNombre(String texto) => texto.toLowerCase()
      .replaceAll(RegExp(r'[áàä]'), 'a').replaceAll(RegExp(r'[éèë]'), 'e')
      .replaceAll(RegExp(r'[íìï]'), 'i').replaceAll(RegExp(r'[óòö]'), 'o')
      .replaceAll(RegExp(r'[úùü]'), 'u').replaceAll('ñ', 'n')
      .replaceAll(RegExp(r'[^a-z0-9 ]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

  int _numeroFederativo(String texto) => int.tryParse(texto.replaceAll('.', '').replaceAll(',', '').replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

  /// Consulta la categoría federativa de un jugador mediante el formulario oficial.
  /// Se envía licencia y nombre cuando están disponibles; la coincidencia final
  /// se comprueba localmente para no aceptar resultados ajenos.
  Future<CategoriaJugadorFederativa?> obtenerCategoriaAsignada({String nombre = '', String licencia = ''}) async {
    final clave = licencia.trim().isNotEmpty ? 'lic:${licencia.trim()}' : 'nom:${_normalizarNombre(nombre)}';
    final existente = _categoriasEnCurso[clave];
    if (existente != null) return existente;
    final peticion = _consultarCategoria(nombre: nombre, licencia: licencia);
    _categoriasEnCurso[clave] = peticion;
    try { return await peticion; } finally { _categoriasEnCurso.remove(clave); }
  }

  Future<CategoriaJugadorFederativa?> _consultarCategoria({required String nombre, required String licencia}) async {
    final respuesta = await _limiterFederacion.run(() => _cliente.post(Uri.parse(_urlCategorias),
      headers: const {'User-Agent': 'Mozilla/5.0', 'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'dni': '', 'numlicencia': licencia, 'nombre': nombre, 'genero': 'T', 'categoria': 'T', 'equipo': 'T'}).timeout(const Duration(seconds: 35)));
    if (respuesta.statusCode != 200) throw Exception('Error HTTP ${respuesta.statusCode} al consultar categorías federativas');
    final html = latin1.decode(respuesta.bodyBytes, allowInvalid: true);
    final doc = html_parser.parse(html);
    for (final tabla in doc.querySelectorAll('table')) {
      final filas = tabla.querySelectorAll('tr');
      if (filas.isEmpty) continue;
      final cabecera = filas.first.text.toLowerCase();
      if (!cabecera.contains('licencia') || !cabecera.contains('jugador') || !cabecera.contains('categoria')) continue;
      for (final fila in filas.skip(1)) {
        final celdas = fila.querySelectorAll('td').map((e) => e.text.trim()).toList();
        if (celdas.length < 3) continue;
        final licenciaFila = celdas[0].replaceAll(RegExp(r'[^0-9]'), '');
        final nombreFila = celdas[1];
        final coincideLicencia = licencia.isNotEmpty && licenciaFila == licencia.replaceAll(RegExp(r'[^0-9]'), '');
        final buscado = _normalizarNombre(nombre);
        final filaNormalizada = _normalizarNombre(nombreFila.replaceFirst(',', ' '));
        final tokensBuscados = buscado.split(' ').where((t) => t.isNotEmpty).toSet();
        final tokensFila = filaNormalizada.split(' ').where((t) => t.isNotEmpty).toSet();
        final coincidenciaTokens = tokensBuscados.isNotEmpty &&
            tokensFila.isNotEmpty &&
            tokensBuscados.intersection(tokensFila).length >=
                (tokensBuscados.length == 1 ? 1 : tokensBuscados.length - 1);
        final coincideNombre = buscado.isNotEmpty &&
            (filaNormalizada == buscado ||
             tokensBuscados.containsAll(tokensFila) ||
             tokensFila.containsAll(tokensBuscados) ||
             coincidenciaTokens);
        if ((licencia.isNotEmpty && coincideLicencia) || (licencia.isEmpty && coincideNombre)) {
          final categoria = celdas[2].trim();
          return CategoriaJugadorFederativa(licencia: licenciaFila, nombre: nombreFila, categoria: categoria, equipo: celdas.length > 3 ? celdas[3] : '');
        }
      }
    }
    return null;
  }

  /// Resuelve el valor real del selector de rankings de la web y después
  /// descarga la tabla. Así evitamos asumir códigos numéricos que pueden cambiar.
  Future<List<FilaRankingJugador>> obtenerRankingPorNombre({
    required String nombreRanking,
    String modalidad = 'ABSOLUTO',
    String nombreJugador = '',
  }) async {
    final pagina = await _obtenerHtml(
      Uri.parse(_urlRankings),
      cacheDuracion: const Duration(minutes: 2),
    );
    final doc = html_parser.parse(pagina);
    final objetivo = _normalizarNombre(nombreRanking);
    String? codigo;
    // En la web móvil los selectores pueden no conservar id/name
    // descriptivos. Buscamos la opción visible en todos los selectores y
    // exigimos coincidencia exacta normalizada para no confundir categoría,
    // modalidad y ranking.
    for (final select in doc.querySelectorAll('select')) {
      for (final opcion in select.querySelectorAll('option')) {
        final texto = _normalizarNombre(opcion.text);
        if (texto == objetivo) {
          final valor = opcion.attributes['value']?.trim() ?? '';
          if (valor.isNotEmpty && valor != '-' && valor != '0') {
            codigo = valor;
            break;
          }
        }
      }
      if (codigo != null) break;
    }
    if (codigo == null) {
      throw StateError('No se encontró en el selector de la Federación el ranking "$nombreRanking".');
    }
    return obtenerRankingCompleto(
      codigoRanking: codigo,
      modalidad: modalidad,
      nombreJugador: nombreJugador,
    );
  }

  /// Descarga el ranking completo elegido. No utiliza el buscador nominal:
  /// se parsean todas las filas devueltas por la Federación.
  Future<List<FilaRankingJugador>> obtenerRankingCompleto({required String codigoRanking, String modalidad = 'ABSOLUTO', String nombreJugador = ''}) async {
    final respuesta = await _limiterFederacion.run(() => _cliente.post(
      Uri.parse(_urlRankings),
      headers: const {
        'User-Agent': 'Mozilla/5.0 (Linux; Android 15) AppleWebKit/537.36 Chrome/120.0 Mobile Safari/537.36',
        'Content-Type': 'application/x-www-form-urlencoded',
        'Referer': _urlRankings,
      },
      body: {'modalidad': modalidad, 'rnk': codigoRanking, 'nombre': nombreJugador.trim()},
    ).timeout(const Duration(seconds: 35)));
    if (respuesta.statusCode != 200) throw Exception('Error HTTP ${respuesta.statusCode} al consultar ranking');
    final html = latin1.decode(respuesta.bodyBytes, allowInvalid: true);
    final doc = html_parser.parse(html);
    for (final tabla in doc.querySelectorAll('table')) {
      final filas = tabla.querySelectorAll('tr');
      if (filas.isEmpty) continue;
      final cabecera = filas.first.querySelectorAll('th,td').map((e) => e.text.trim().toLowerCase()).toList();
      if (cabecera.length < 3 || !cabecera.first.contains('pos') || !cabecera[1].contains('jugador')) continue;
      final salida = <FilaRankingJugador>[];
      for (final fila in filas.skip(1)) {
        final celdas = fila.querySelectorAll('td').map((e) => e.text.trim()).toList();
        if (celdas.length < 3) continue;
        final posicion = _numeroFederativo(celdas[0]);
        final nombre = celdas[1].trim();
        final puntos = _numeroFederativo(celdas[2]);
        final enlaceJugador = fila.querySelector('a[href*="Historico_Liga"]');
        final urlFicha = enlaceJugador == null
            ? ''
            : Uri.parse(_urlRankings).resolve(
                enlaceJugador.attributes['href'] ?? '',
              ).toString();
        if (posicion > 0 && nombre.isNotEmpty) {
          salida.add(FilaRankingJugador(
            posicion: posicion,
            nombre: nombre,
            puntos: puntos,
            urlFicha: urlFicha,
          ));
        }
      }
      return salida;
    }
    throw Exception('La Federación no devolvió una tabla de ranking reconocible.');
  }

  /// Recupera posición, puntos actuales y variación acumulada de la temporada
  /// desde el ranking de Liga y la ficha individual enlazada en su nombre.
  Future<DatosRankingLigaJugador?> obtenerDatosRankingLigaJugador({
    required List<FilaRankingJugador> ranking,
    required String nombreCompleto,
    required String equipo,
    required String genero,
  }) async {
    // El ranking completo se descarga una sola vez al inicio de la sincronización
    // y se reutiliza para todos los jugadores de este género.
    var filas = ranking;
    if (filas.isEmpty) {
      throw StateError('No hay ranking precargado para el género $genero.');
    }

    final nombreObjetivo = _normalizarNombre(nombreCompleto);
    final tokensObjetivo = nombreObjetivo.split(' ').where((t) => t.isNotEmpty).toList();
    var coincidencias = filas.where((fila) {
      final nombreFila = _normalizarNombre(fila.nombre.replaceAll(',', ' '));
      if (nombreFila == nombreObjetivo) return true;
      final tokensFila = nombreFila.split(' ').where((t) => t.isNotEmpty).toList();
      if (tokensObjetivo.length < 2 || tokensFila.length != tokensObjetivo.length) {
        return false;
      }
      // El formulario oficial limita el nombre a 20 caracteres. Por eso la
      // última palabra del ranking puede aparecer cortada (p. ej. TOC por TOCA).
      for (var i = 0; i < tokensFila.length - 1; i++) {
        if (tokensFila[i] != tokensObjetivo[i]) return false;
      }
      final ultimaFila = tokensFila.last;
      final ultimaObjetivo = tokensObjetivo.last;
      return ultimaFila.length >= 2 &&
          (ultimaObjetivo.startsWith(ultimaFila) ||
              ultimaFila.startsWith(ultimaObjetivo));
    }).toList();

    // El formulario de la Federación no siempre aplica el filtro nominal.
    // Si la búsqueda parcial no encuentra el jugador, descargamos el ranking
    // absoluto completo y repetimos la identificación localmente.
    if (coincidencias.isEmpty) {
      filas = await obtenerRankingPorNombre(
        nombreRanking: 'RANKING LIGA $sufijo',
        modalidad: 'ABSOLUTO',
      );
      coincidencias = filas.where((fila) {
        final nombreFila = _normalizarNombre(fila.nombre.replaceAll(',', ' '));
        if (nombreFila == nombreObjetivo) return true;
        final tokensFila = nombreFila.split(' ').where((t) => t.isNotEmpty).toList();
        if (tokensObjetivo.length < 2 || tokensFila.length != tokensObjetivo.length) {
          return false;
        }
        for (var i = 0; i < tokensFila.length - 1; i++) {
          if (tokensFila[i] != tokensObjetivo[i]) return false;
        }
        final ultimaFila = tokensFila.last;
        final ultimaObjetivo = tokensObjetivo.last;
        return ultimaFila.length >= 2 &&
            (ultimaObjetivo.startsWith(ultimaFila) ||
                ultimaFila.startsWith(ultimaObjetivo));
      }).toList();
    }
    if (coincidencias.isEmpty) return null;

    FilaRankingJugador seleccionada;
    if (coincidencias.length == 1) {
      seleccionada = coincidencias.single;
    } else {
      final equipoObjetivo = _normalizarNombre(equipo);
      final compatibles = <FilaRankingJugador>[];
      for (final fila in coincidencias) {
        if (fila.urlFicha.isEmpty) continue;
        final historial = await _leerHistorialLigaJugadorCompartido(fila.urlFicha);
        if (historial.equipo.isNotEmpty &&
            _normalizarNombre(historial.equipo) == equipoObjetivo) {
          compatibles.add(fila);
        }
      }
      // No asignamos datos arbitrariamente si persiste una duplicidad.
      if (compatibles.length != 1) {
        throw StateError(
          'Jugador duplicado en el ranking: no se puede identificar '
          'inequívocamente a $nombreCompleto del equipo $equipo.',
        );
      }
      seleccionada = compatibles.single;
    }

    if (seleccionada.urlFicha.isEmpty) {
      throw StateError(
        'La Federación no proporciona el enlace a la ficha de Liga de '
        '$nombreCompleto.',
      );
    }

    final historial = await _leerHistorialLigaJugadorCompartido(seleccionada.urlFicha);
    if (historial.filas == 0) {
      throw StateError(
        'La ficha de Liga de $nombreCompleto no contiene partidos de la temporada.',
      );
    }

    return DatosRankingLigaJugador(
      posicion: seleccionada.posicion,
      puntos: seleccionada.puntos,
      variacionTemporada: historial.variacion,
      equipoFederacion: historial.equipo,
      historico: historial.historico,
      urlFicha: seleccionada.urlFicha,
    );
  }

  Future<({
    int variacion,
    String equipo,
    int filas,
    List<FilaHistoricoLigaJugador> historico,
  })> _leerHistorialLigaJugador(String url) async {
    final uri = Uri.parse(url);
    final pagina = await _obtenerHtml(
      uri,
      cacheDuracion: const Duration(minutes: 5),
    );
    final doc = html_parser.parse(pagina);

    String normalizarCabecera(String valor) => _normalizarNombre(valor)
        .replaceAll(' ', '')
        .replaceAll('/', '')
        .replaceAll('-', '');

    int buscarColumna(List<String> cabeceras, List<String> alias) {
      final normalizadas = cabeceras.map(normalizarCabecera).toList();
      for (final candidato in alias) {
        final clave = normalizarCabecera(candidato);
        final indice = normalizadas.indexWhere((e) => e == clave);
        if (indice >= 0) return indice;
      }
      for (final candidato in alias) {
        final clave = normalizarCabecera(candidato);
        final indice = normalizadas.indexWhere((e) => e.contains(clave));
        if (indice >= 0) return indice;
      }
      return -1;
    }

    String celda(List<String> celdas, int indice) =>
        indice >= 0 && indice < celdas.length ? celdas[indice].trim() : '';

    bool? interpretarGana(String valor) {
      final texto = _normalizarNombre(valor);
      if (texto.isEmpty || texto == '-' || texto == 's/d') return null;
      if (['si', 's', 'true', '1', 'ganado', 'ganada', 'victoria', 'v', 'g']
          .contains(texto)) {
        return true;
      }
      if (['no', 'n', 'false', '0', 'perdido', 'perdida', 'derrota', 'd']
          .contains(texto)) {
        return false;
      }
      if (texto.contains('gan')) return true;
      if (texto.contains('perd') || texto.contains('derrot')) return false;
      return null;
    }

    List<String> separarNombres(String valor) => valor
        .split(RegExp(r'\s*/\s*|\s*&\s*|\s*\+\s*'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);

    for (final tabla in doc.querySelectorAll('table')) {
      final filas = tabla.querySelectorAll('tr');
      if (filas.length < 2) continue;
      final cabeceras = filas.first
          .querySelectorAll('th,td')
          .map((celda) => celda.text.trim())
          .toList();
      final indiceSuma = buscarColumna(cabeceras, ['Suma/Resta', 'Suma Resta']);
      final indiceEquipo = buscarColumna(cabeceras, ['Equipo juega', 'Equipo']);
      if (indiceSuma < 0) continue;

      final indiceFecha = buscarColumna(cabeceras, ['Fecha', 'Día']);
      final indiceJornada = buscarColumna(cabeceras, ['Jornada']);
      final indiceRival = buscarColumna(
        cabeceras,
        ['Equipo rival', 'Equipo contrario', 'Rival'],
      );
      final indicePareja = buscarColumna(
        cabeceras,
        ['Pareja', 'Compañero', 'Compañera'],
      );
      final indiceRivales = buscarColumna(
        cabeceras,
        ['Rivales', 'Pareja rival', 'Pareja contraria'],
      );
      final indiceResultado = buscarColumna(
        cabeceras,
        ['Resultado', 'Marcador', 'Resultado individual'],
      );
      final indiceGana = buscarColumna(
        cabeceras,
        ['Gana', 'Ganado', 'Victoria', 'Resultado partido'],
      );
      final indiceCategoria = buscarColumna(cabeceras, ['Categoría', 'Categoria']);

      var variacion = 0;
      var registros = 0;
      var equipo = '';
      final historico = <FilaHistoricoLigaJugador>[];

      for (final fila in filas.skip(1)) {
        final celdas = fila.querySelectorAll('td').map((e) => e.text.trim()).toList();
        if (celdas.length <= indiceSuma) continue;

        final textoSuma = celda(celdas, indiceSuma);
        if (textoSuma.isNotEmpty && textoSuma != '-') {
          final normalizado = textoSuma
              .replaceAll('.', '')
              .replaceAll(',', '')
              .replaceAll(RegExp(r'[^0-9+-]'), '');
          final valor = int.tryParse(normalizado);
          if (valor != null) {
            variacion += valor;
            registros++;
          }
        }

        if (equipo.isEmpty) equipo = celda(celdas, indiceEquipo);

        final resultado = celda(celdas, indiceResultado);
        final parciales = RegExp(r'(\d{1,2})\s*[/\-:]\s*(\d{1,2})')
            .allMatches(resultado)
            .toList();
        var setsFavor = 0;
        var setsContra = 0;
        var juegosFavor = 0;
        var juegosContra = 0;
        for (final parcial in parciales) {
          final a = int.tryParse(parcial.group(1) ?? '') ?? 0;
          final b = int.tryParse(parcial.group(2) ?? '') ?? 0;
          juegosFavor += a;
          juegosContra += b;
          if (a > b) {
            setsFavor++;
          } else if (b > a) {
            setsContra++;
          }
        }

        var gana = interpretarGana(celda(celdas, indiceGana));
        if (gana == null && parciales.isNotEmpty && setsFavor != setsContra) {
          gana = setsFavor > setsContra;
        } else if (gana != null && parciales.isNotEmpty) {
          // El marcador de la ficha se expresa desde el lado ganador; si no
          // coincide con el campo Gana, invertimos los parciales para mantener
          // sets/juegos siempre desde la perspectiva del jugador.
          final marcadorIndicaVictoria = setsFavor > setsContra;
          if (marcadorIndicaVictoria != gana) {
            final anteriorSetsFavor = setsFavor;
            setsFavor = setsContra;
            setsContra = anteriorSetsFavor;
            final anteriorJuegosFavor = juegosFavor;
            juegosFavor = juegosContra;
            juegosContra = anteriorJuegosFavor;
          }
        }

        final fecha = celda(celdas, indiceFecha);
        final jornada = celda(celdas, indiceJornada);
        final equipoRival = celda(celdas, indiceRival);
        final pareja = separarNombres(celda(celdas, indicePareja));
        final rivales = celda(celdas, indiceRivales);
        final categoria = celda(celdas, indiceCategoria);

        // No generamos filas vacías a partir de separadores o totales.
        if (fecha.isEmpty &&
            jornada.isEmpty &&
            equipoRival.isEmpty &&
            pareja.isEmpty &&
            rivales.isEmpty &&
            resultado.isEmpty) {
          continue;
        }

        historico.add(FilaHistoricoLigaJugador(
          fecha: fecha,
          jornada: jornada,
          equipoRival: equipoRival,
          pareja: pareja,
          rivales: rivales,
          resultado: resultado,
          categoria: categoria,
          gana: gana,
          resultadoValido: parciales.isNotEmpty,
          setsFavor: setsFavor,
          setsContra: setsContra,
          juegosFavor: juegosFavor,
          juegosContra: juegosContra,
        ));
      }

      return (
        variacion: variacion,
        equipo: equipo,
        filas: registros,
        historico: List<FilaHistoricoLigaJugador>.unmodifiable(historico),
      );
    }
    throw StateError('No se encontró la columna Suma/Resta en la ficha de Liga.');
  }

  /// Devuelve la mejor fila (menor posición) para el nombre completo indicado.
  FilaRankingJugador? buscarJugadorEnRanking(List<FilaRankingJugador> ranking, String nombreCompleto) {
    // La Federación publica nombres en distintos órdenes y, en ocasiones,
    // omite segundos nombres o utiliza iniciales. Primero buscamos coincidencia
    // exacta normalizada; después comparamos tokens completos sin depender del orden.
    final objetivo = _normalizarNombre(nombreCompleto);
    if (objetivo.isEmpty) return null;
    final tokensObjetivo = objetivo.split(' ').where((t) => t.isNotEmpty).toSet();

    final exactas = ranking.where((f) {
      final nombreFila = _normalizarNombre(f.nombre.replaceFirst(',', ' '));
      return nombreFila == objetivo;
    }).toList()..sort((a, b) => a.posicion.compareTo(b.posicion));
    if (exactas.isNotEmpty) return exactas.first;

    final puntuadas = <({FilaRankingJugador fila, int puntos})>[];
    for (final fila in ranking) {
      final normalizado = _normalizarNombre(fila.nombre.replaceFirst(',', ' '));
      final tokensFila = normalizado.split(' ').where((t) => t.isNotEmpty).toSet();
      if (tokensFila.isEmpty) continue;
      final comunes = tokensObjetivo.intersection(tokensFila).length;
      // Acepta orden distinto y abreviaturas de una letra, pero exige que
      // coincidan al menos dos tokens y que no haya contradicción de apellidos.
      var inicialesCompatibles = true;
      for (final tokenFila in tokensFila) {
        if (tokenFila.length == 1 &&
            !tokensObjetivo.any((t) => t.startsWith(tokenFila))) {
          inicialesCompatibles = false;
          break;
        }
      }
      final cobertura = comunes / tokensObjetivo.length;
      if (inicialesCompatibles && comunes >= 2 && cobertura >= 0.66) {
        puntuadas.add((fila: fila, puntos: comunes));
      }
    }
    if (puntuadas.isEmpty) return null;
    puntuadas.sort((a, b) {
      final porCoincidencia = b.puntos.compareTo(a.puntos);
      return porCoincidencia != 0
          ? porCoincidencia
          : a.fila.posicion.compareTo(b.fila.posicion);
    });
    // Si hay empate en coincidencia no elegimos arbitrariamente a otro jugador.
    if (puntuadas.length > 1 &&
        puntuadas[0].puntos == puntuadas[1].puntos) {
      return null;
    }
    return puntuadas.first.fila;
  }

  /// Precarga categorías sin bloquear la apertura de la ficha de partido.
  /// Las consultas simultáneas del mismo nombre se comparten en memoria.
  Future<void> precargarCategorias(Iterable<String> nombres) async {
    final unicos = nombres.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet();
    await Future.wait(unicos.map((nombre) async {
      try { await obtenerCategoriaAsignada(nombre: nombre); } catch (_) { /* reintento en próxima apertura */ }
    }));
  }

  /// Precarga las clasificaciones y calendarios de todos los grupos de la
  /// temporada actual. Se ejecuta en segundo plano desde main.dart y reutiliza
  /// exactamente los mismos métodos que las pantallas, por lo que las páginas
  /// quedan disponibles en memoria y en SQLite para la navegación posterior.
  Future<void> precargarTemporadaActual({int gruposEnParalelo = 2}) async {
    final ligas = await obtenerLigas();
    final actuales = ligas
        .where((liga) => !liga.esEscolar && !liga.esHistorica)
        .toList(growable: false);
    final trabajos = <({String id, String genero, String fase, String grupo})>[];

    for (final liga in actuales) {
      final id = Uri.tryParse(liga.url)?.queryParameters['id'];
      if (id == null || id.isEmpty) continue;
      for (final genero in const ['M', 'F']) {
        try {
          final fases = await obtenerFases(idCompeticion: id, genero: genero);
          for (final fase in fases) {
            try {
              final grupos = await obtenerGrupos(
                idCompeticion: id,
                genero: genero,
                fase: fase.valor,
              );
              for (final grupo in grupos) {
                trabajos.add((
                  id: id,
                  genero: genero,
                  fase: fase.valor,
                  grupo: grupo.valor,
                ));
              }
            } catch (_) {
              // Un grupo/fase no publicado todavía no impide precargar el resto.
            }
          }
        } catch (_) {
          // Si una modalidad falla, se continúa con las demás.
        }
      }
    }

    final limite = gruposEnParalelo.clamp(1, 4).toInt();
    for (var inicio = 0; inicio < trabajos.length; inicio += limite) {
      final lote = trabajos.skip(inicio).take(limite).toList();
      await Future.wait(lote.map((trabajo) async {
        try {
          // La primera consulta trae clasificación y nombres; la segunda
          // recorre las jornadas para guardar fechas, sedes, tandas y enlaces.
          await obtenerDatosGrupo(
            idCompeticion: trabajo.id,
            genero: trabajo.genero,
            fase: trabajo.fase,
            grupo: trabajo.grupo,
          );
          await obtenerCalendarioGrupoCompleto(
            idCompeticion: trabajo.id,
            genero: trabajo.genero,
            fase: trabajo.fase,
            grupo: trabajo.grupo,
          );
        } catch (_) {
          // Las pantallas podrán recuperar ese grupo bajo demanda.
        }
      }));
    }
  }

  Future<List<Competicion>> obtenerLigas() async {
    final uri = Uri.parse(_url);
    final html = await _obtenerHtml(
      uri,
      cacheDuracion: const Duration(minutes: 5),
    );
    final documento = html_parser.parse(html);
    final articulos = documento.querySelectorAll('article.post');
    final ligas = <Competicion>[];

    for (final articulo in articulos) {
      final enlace = articulo.querySelector('header h4 a');
      final nombre = enlace?.text.trim();
      final ruta = enlace?.attributes['href'] ?? '';
      final urlCompleta = uri
          .resolve(ruta)
          .toString()
          .replaceFirst('/Liga_previo?', '/Liga_Calendario?');
      final fechas = articulo.querySelector('time')?.text.trim() ?? '';

      if (nombre != null && nombre.isNotEmpty) {
        ligas.add(
          Competicion(nombre: nombre, url: urlCompleta, fechas: fechas),
        );
      }
    }
    return ligas;
  }

  /// Localiza el enlace de detalle en el listado oficial de equipos y lee
  /// la plantilla. No contiene identificadores particulares de ningún equipo.
  Future<List<JugadorPlantilla>> obtenerPlantillaEquipo({
    required String idCompeticion,
    required String grupo,
    required String nombreEquipo,
  }) async {
    final uriListado = Uri.https(_dominioCalendario, '/Liga_ListadoEquipos', {
      'id': idCompeticion,
      'grupo': grupo,
    });
    final htmlListado = await _obtenerHtml(uriListado);
    final listado = html_parser.parse(htmlListado);
    final objetivo = _normalizar(nombreEquipo);
    Uri? uriDetalle;

    // Buscamos un enlace de detalle dentro de la fila cuyo texto corresponde
    // al equipo seleccionado. El ID de equipo se obtiene del enlace real.
    for (final enlace in listado.querySelectorAll(
      'a[href*="Liga_DetalleEquipo"]',
    )) {
      var nodo = enlace.parent;
      while (nodo != null && nodo.localName != 'tr') {
        nodo = nodo.parent;
      }
      final contexto = _normalizar('${nodo?.text ?? ''} ${enlace.text}');
      if (contexto.contains(objetivo) || objetivo.contains(contexto)) {
        final href = enlace.attributes['href'];
        if (href != null && href.isNotEmpty) {
          uriDetalle = uriListado.resolve(href);
          break;
        }
      }
    }

    // Algunos diseños no envuelven la fila completa en una tabla. Como
    // respaldo, inspeccionamos los contenedores cercanos al enlace.
    if (uriDetalle == null) {
      for (final enlace in listado.querySelectorAll(
        'a[href*="Liga_DetalleEquipo"]',
      )) {
        final contexto = _normalizar(
          '${enlace.parent?.parent?.text ?? ''} ${enlace.text}',
        );
        if (contexto.contains(objetivo)) {
          final href = enlace.attributes['href'];
          if (href != null && href.isNotEmpty) {
            uriDetalle = uriListado.resolve(href);
            break;
          }
        }
      }
    }

    if (uriDetalle == null) {
      throw Exception(
        'No se encontró el acceso oficial a la plantilla de "$nombreEquipo" en el listado de equipos.',
      );
    }

    final htmlDetalle = await _obtenerHtml(uriDetalle);
    final documento = html_parser.parse(htmlDetalle);

    // La ficha oficial usa celdas <td> para los encabezados, no <th>.
    // Identificamos la tabla por su primera fila y usamos los encabezados
    // para localizar las columnas, sin depender de su orden exacto.
    for (final tabla in documento.querySelectorAll('table')) {
      final filas = tabla.querySelectorAll('tr');
      if (filas.isEmpty) continue;

      var indiceCabecera = -1;
      Map<String, int> columnas = {};
      for (var i = 0; i < filas.length; i++) {
        final celdas = filas[i].querySelectorAll('th, td');
        final etiquetas = <String>[];
        for (final celda in celdas) {
          etiquetas.add(_normalizar(celda.text));
        }
        final textoCabeceras = etiquetas.join(' ');
        if (textoCabeceras.contains('apellido1') &&
            textoCabeceras.contains('apellido2') &&
            textoCabeceras.contains('nombre') &&
            textoCabeceras.contains('puntos')) {
          indiceCabecera = i;
          for (var j = 0; j < etiquetas.length; j++) {
            final etiqueta = etiquetas[j];
            if (etiqueta == 'num' || etiqueta == 'numero') {
              columnas['numero'] = j;
            } else if (etiqueta.contains('apellido1')) {
              columnas['apellido1'] = j;
            } else if (etiqueta.contains('apellido2')) {
              columnas['apellido2'] = j;
            } else if (etiqueta == 'nombre') {
              columnas['nombre'] = j;
            } else if (etiqueta == 'puntos') {
              columnas['puntos'] = j;
            } else if (etiqueta.contains('categoria') || etiqueta == 'cat' || etiqueta == 'sigla') {
              columnas['categoriaEdad'] = j;
            }
          }
          break;
        }
      }

      if (indiceCabecera < 0) continue;
      final jugadores = <JugadorPlantilla>[];
      for (var i = indiceCabecera + 1; i < filas.length; i++) {
        final celdas = filas[i].querySelectorAll('td');
        final maxIndice = [
          columnas['numero'] ?? 0,
          columnas['apellido1'] ?? 1,
          columnas['apellido2'] ?? 2,
          columnas['nombre'] ?? 3,
          columnas['puntos'] ?? 5,
          columnas['categoriaEdad'] ?? 0,
        ].reduce((a, b) => a > b ? a : b);
        if (celdas.length <= maxIndice) continue;

        final numero = _leerNumero(celdas[columnas['numero'] ?? 0].text);
        final apellido1 = celdas[columnas['apellido1'] ?? 1].text.trim();
        final apellido2 = celdas[columnas['apellido2'] ?? 2].text.trim();
        final nombre = celdas[columnas['nombre'] ?? 3].text.trim();
        final puntos = _leerNumero(celdas[columnas['puntos'] ?? 5].text);
        final categoriaEdad = columnas.containsKey('categoriaEdad') ? celdas[columnas['categoriaEdad']!].text.trim().toUpperCase() : 'ABS';
        if (numero <= 0 || nombre.isEmpty || apellido1.isEmpty) continue;

        jugadores.add(
          JugadorPlantilla(
            posicion: numero,
            nombre: nombre,
            apellido1: apellido1,
            apellido2: apellido2,
            puntosFederacion: puntos,
            categoriaEdad: categoriaEdad.isEmpty ? 'ABS' : categoriaEdad,
          ),
        );
      }
      if (jugadores.isNotEmpty) {
        jugadores.sort((a, b) => a.posicion.compareTo(b.posicion));
        return jugadores;
      }
    }
    throw Exception(
      'Se abrió la ficha de "$nombreEquipo", pero no se identificaron las columnas de jugadores. La Federación puede haber cambiado el formato de la tabla.',
    );
  }

  String _normalizar(String texto) => texto
      .toLowerCase()
      .replaceAll(RegExp(r'[áàä]'), 'a')
      .replaceAll(RegExp(r'[éèë]'), 'e')
      .replaceAll(RegExp(r'[íìï]'), 'i')
      .replaceAll(RegExp(r'[óòö]'), 'o')
      .replaceAll(RegExp(r'[úùü]'), 'u')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');

  List<EquipoClasificacion> crearClasificacionProvisional(
    List<String> nombresEquipos,
  ) {
    final nombresOrdenados =
        nombresEquipos
            .map((nombre) => nombre.trim())
            .where(
              (nombre) =>
                  nombre.isNotEmpty && _normalizar(nombre) != 'localvisitante',
            )
            .toSet()
            .toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return List.generate(
      nombresOrdenados.length,
      (indice) =>
          EquipoClasificacion.provisional(nombresOrdenados[indice], indice + 1),
    );
  }

  Uri _uriCalendario({
    required String idCompeticion,
    required String genero,
    required String fase,
    required String grupo,
  }) {
    return Uri.https(_dominioCalendario, '/Liga_Calendario', {
      'id': idCompeticion,
      'genero': genero,
      'fase': fase,
      'grupo': grupo,
      'jornada': '--',
    });
  }

  Future<DatosCalendario> obtenerCalendarioGrupo({
    required String idCompeticion,
    required String genero,
    required String fase,
    required String grupo,
    required String jornada,
  }) async {
    final uri = Uri.https(_dominioCalendario, '/Liga_Calendario', {
      'id': idCompeticion,
      'genero': genero,
      'fase': fase,
      'grupo': grupo,
      'jornada': jornada,
    });
    final documento = html_parser.parse(await _obtenerHtml(uri));
    final selector = documento.querySelector('#jornada');
    if (selector == null) {
      throw Exception('No se encontró el selector de jornadas');
    }
    final jornadas = selector
        .querySelectorAll('option')
        .map((opcion) {
          final valor = opcion.attributes['value'] ?? '--';
          return JornadaCalendario(valor: valor, nombre: opcion.text.trim());
        })
        .where((j) => j.valor != '--' && j.valor.isNotEmpty)
        .toList();

    final tablas = documento.querySelectorAll('table');
    for (final tabla in tablas) {
      final filas = tabla.querySelectorAll('tr');
      if (filas.isEmpty) continue;
      final cabecera = filas.first.querySelectorAll('td.estiloequipos');
      if (cabecera.length < 2 ||
          _normalizar(cabecera.first.text) != 'localvisitante') {
        continue;
      }
      final equiposVisitantes = cabecera
          .skip(1)
          .map((c) => c.text.trim())
          .toList();
      final partidos = <PartidoCalendario>[];
      for (final fila in filas.skip(1)) {
        final celdas = fila.querySelectorAll('td');
        if (celdas.length < equiposVisitantes.length + 1) continue;
        final local = celdas.first.text.trim();
        if (local.isEmpty || _normalizar(local) == 'localvisitante') continue;
        for (var i = 0; i < equiposVisitantes.length; i++) {
          final celda = celdas[i + 1];
          if (celda.classes.contains('nulo')) continue;
          final visitante = equiposVisitantes[i];
          final enlaces = celda.querySelectorAll('a[href]');
          String urlAlineaciones = '';
          String urlResultado = '';
          // El estado puede estar indicado por clases CSS en la propia celda
          // o en alguno de sus elementos hijos. No dependemos únicamente del texto.
          final estadoHtml = <String>[
            celda.attributes['class'] ?? '',
            celda.innerHtml,
            ...celda.querySelectorAll('[class], [title], [aria-label]').map(
              (elemento) =>
                  '${elemento.attributes['class'] ?? ''} '
                  '${elemento.attributes['title'] ?? ''} '
                  '${elemento.attributes['aria-label'] ?? ''}',
            ),
          ].join(' ').toLowerCase();
          final tieneClaseCerrados =
              celda.classes.contains('cerrados') ||
              celda.querySelector('.cerrados') != null ||
              RegExp(r'\bcerrados\b').hasMatch(estadoHtml);
          final tieneClaseSinValidar =
              celda.classes.contains('sinvalidar') ||
              celda.querySelector('.sinvalidar') != null ||
              RegExp(r'\bsinvalidar\b').hasMatch(estadoHtml);
          var resultadoValidado = tieneClaseCerrados;
          for (final enlace in enlaces) {
            final href = enlace.attributes['href'];
            if (href == null || href.isEmpty) continue;
            final url = uri.resolve(href).toString();
            final pista = '${enlace.text} $href '
                '${enlace.attributes['title'] ?? ''} '
                '${enlace.attributes['class'] ?? ''}'.toLowerCase();
            if (pista.contains('alineacion')) urlAlineaciones = url;
            if (pista.contains('resultado')) {
              urlResultado = url;
              if (RegExp(r'validado|validada|confirmado|confirmada')
                  .hasMatch(pista)) {
                resultadoValidado = true;
              }
            }
          }
          final lineas =
              html_parser
                  .parseFragment(
                    celda.innerHtml.replaceAll(
                      RegExp(r'<br\s*/?>', caseSensitive: false),
                      '\n',
                    ),
                  )
                  .text ??
              '';
          final lineasCalendario = lineas
              .split(RegExp(r'[\r\n]+'))
              .map((linea) => linea.trim())
              .where(
                (linea) =>
                    linea.isNotEmpty,
              )
              .toList();
          final texto = lineasCalendario
              .join(' ')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          if (visitante.isEmpty || texto.isEmpty) continue;
          final detalle = texto
              .replaceAll(RegExp(r'Alineaciones', caseSensitive: false), '')
              .replaceAll(RegExp(r'Resultado', caseSensitive: false), '')
              .trim();
          final patronFecha = RegExp(
            r'\b\d{1,2}[/-]\d{1,2}(?:[/-]\d{4})?\b|\b\d{1,2}\s+(?:de\s+)?(?:jan(?:uary)?|ene(?:ro)?|feb(?:ruary|rero)?|mar(?:ch|zo)?|apr(?:il)?|abr(?:il)?|may(?:o)?|jun(?:e|io)?|jul(?:y|io)?|aug(?:ust)?|ago(?:sto)?|sep(?:tember|tiembre)?|oct(?:ober|ubre)?|nov(?:ember|iembre)?|dec(?:ember)?|dic(?:iembre)?)(?:\s+de)?(?:\s+\d{4})?\b',
            caseSensitive: false,
          );
          // Conservamos el intervalo completo cuando la Federación publica
          // un fin de semana (por ejemplo, "del 21/11 al 23/11"). En la ficha
          // de equipo se representará como VS si no hay día/hora concretos,
          // mientras que el calendario general seguirá mostrando el intervalo.
          final rangoFechas = RegExp(
            r'\b(?:del|desde)\s+\d{1,2}[/-]\d{1,2}(?:[/-]\d{2,4})?\s+(?:al|hasta)\s+\d{1,2}[/-]\d{1,2}(?:[/-]\d{2,4})?',
            caseSensitive: false,
          ).firstMatch(texto)?.group(0);
          final fechaHora = rangoFechas ?? patronFecha.firstMatch(texto)?.group(0) ?? '';
          final hora = RegExp(r'\b\d{1,2}:\d{2}\s*h?\b', caseSensitive: false)
                  .firstMatch(texto)
                  ?.group(0)
                  ?.replaceAll(RegExp(r'\s*h$', caseSensitive: false), '') ??
              '';
          final tandas = lineasCalendario
              .map((linea) => RegExp(r'\btandas\s*:?\s*(.*)', caseSensitive: false)
                  .firstMatch(linea)?.group(1)?.trim() ?? '')
              .firstWhere((valor) => valor.isNotEmpty, orElse: () => '');
          final sedeLineas = lineasCalendario.map((linea) {
            return linea
                .replaceAll(patronFecha, '')
                .replaceAll(RegExp(r'\b\d{1,2}:\d{2}\s*h?\b', caseSensitive: false), '')
                .replaceAll(RegExp(r'\b(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo|mon|tue|wed|thu|fri|sat|sun)\b', caseSensitive: false), '')
                .replaceAll(RegExp(r'\btandas\s*:?\s*.*$', caseSensitive: false), '')
                .replaceAll(RegExp(r'\b(?:alineaciones?|resultado|acta)\b', caseSensitive: false), '')
                .replaceAll(RegExp(r'\b\d+\s*[-/:]\s*\d+\b'), '')
                .replaceAll(RegExp(r'\b\d+\s*/\s*\d+\b'), '')
                .replaceAll(RegExp(r'^\s*sede\s*:?\s*', caseSensitive: false), '')
                .trim();
          }).where((linea) => linea.isNotEmpty).toList();
          final sede = sedeLineas.join(' · ');
          // La Federación publica el marcador dentro del enlace Liga_Resultado
          // (por ejemplo, "4/1") y añade después otro enlace llamado "Acta".
          // Leer el texto del enlace evita perder el marcador al limpiar el HTML.
          final enlaceMarcador = enlaces.cast<dynamic>().firstWhere(
            (enlace) => (enlace.attributes['href'] ?? '')
                .toLowerCase().contains('liga_resultado'),
            orElse: () => null,
          );
          final textoMarcador = enlaceMarcador == null
              ? ''
              : enlaceMarcador.text.trim();
          final resultadoMatch = RegExp(
            r'^\s*(\d+)\s*[/:-]\s*(\d+)\s*$',
          ).firstMatch(textoMarcador);
          final resultado = resultadoMatch == null
              ? ''
              : '${resultadoMatch.group(1)} - ${resultadoMatch.group(2)}';
          partidos.add(
            PartidoCalendario(
              local: local,
              visitante: visitante,
              jornada: jornada,
              fecha: fechaHora.replaceFirst(RegExp(r'\s+\d{1,2}:\d{2}$'), ''),
              hora: hora,
              sede: sede,
              tandas: tandas,
              resultado: resultado,
              detalle: detalle,
              urlAlineaciones: urlAlineaciones,
              urlResultado: urlResultado,
              resultadoProvisional: resultado.isNotEmpty &&
                  (tieneClaseSinValidar ||
                   !(resultadoValidado || RegExp(
                     r'(?<!no )(?<!sin )\b(?:validado|validada|confirmado|confirmada)\b',
                     caseSensitive: false,
                   ).hasMatch('${celda.text} ${celda.innerHtml}'))),
              resultadoValidado: resultado.isNotEmpty &&
                  !tieneClaseSinValidar &&
                  (resultadoValidado || RegExp(
                    r'(?<!no )(?<!sin )\b(?:validado|validada|confirmado|confirmada)\b',
                    caseSensitive: false,
                  ).hasMatch('${celda.text} ${celda.innerHtml}')),
            ),
          );
        }
      }
      return DatosCalendario(jornadas: jornadas, partidos: partidos);
    }
    return DatosCalendario(jornadas: jornadas, partidos: const []);
  }


  /// Recupera únicamente las cinco jornadas más recientes del grupo.
  /// Primero lee el selector (una petición) y después consulta esas jornadas
  /// en paralelo, conservando el número/nombre real de cada una.

  /// Lee el selector oficial y consulta en paralelo las cinco últimas jornadas
  /// cuya fecha de inicio ya ha llegado. Cada partido queda etiquetado con su
  /// jornada real para poder alinear la racha entre todos los equipos.
  Future<DatosCalendario> obtenerUltimasJornadasGrupo({
    required String idCompeticion,
    required String genero,
    required String fase,
    required String grupo,
    int cantidad = 5,
  }) async {
    final base = await obtenerCalendarioGrupo(
      idCompeticion: idCompeticion,
      genero: genero,
      fase: fase,
      grupo: grupo,
      jornada: '--',
    );
    if (base.jornadas.isEmpty) return base;

    DateTime? fechaInicio(JornadaCalendario jornada) {
      final match = RegExp(
        r'(\d{1,2})/(\d{1,2})/(\d{4})',
      ).firstMatch(jornada.nombre);
      if (match == null) return null;
      return DateTime(
        int.parse(match.group(3)!),
        int.parse(match.group(2)!),
        int.parse(match.group(1)!),
      );
    }

    int numero(JornadaCalendario jornada) =>
        int.tryParse(jornada.valor) ??
        int.tryParse(RegExp(r'\d+').firstMatch(jornada.nombre)?.group(0) ?? '') ??
        -1;

    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final iniciadas = base.jornadas.where((j) {
      final inicio = fechaInicio(j);
      return inicio != null && !inicio.isAfter(hoy);
    }).toList()
      ..sort((a, b) => numero(a).compareTo(numero(b)));

    final seleccionadas = iniciadas.length <= cantidad
        ? iniciadas
        : iniciadas.sublist(iniciadas.length - cantidad);
    if (seleccionadas.isEmpty) {
      return DatosCalendario(jornadas: const [], partidos: const []);
    }

    final respuestas = await Future.wait(seleccionadas.map((jornada) async {
      try {
        final datos = await obtenerCalendarioGrupo(
          idCompeticion: idCompeticion,
          genero: genero,
          fase: fase,
          grupo: grupo,
          jornada: jornada.valor,
        );
        return MapEntry(jornada, datos.partidos);
      } catch (_) {
        return MapEntry(jornada, <PartidoCalendario>[]);
      }
    }));

    final partidos = <PartidoCalendario>[];
    for (final respuesta in respuestas) {
      for (final partido in respuesta.value) {
        partidos.add(PartidoCalendario(
          local: partido.local,
          visitante: partido.visitante,
          jornada: respuesta.key.valor,
          fecha: partido.fecha,
          hora: partido.hora,
          sede: partido.sede,
          tandas: partido.tandas,
          resultado: partido.resultado,
          detalle: partido.detalle,
          urlAlineaciones: partido.urlAlineaciones,
          urlResultado: partido.urlResultado,
          resultadoProvisional: partido.resultadoProvisional,
          resultadoValidado: partido.resultadoValidado,
        ));
      }
    }
    return DatosCalendario(jornadas: seleccionadas, partidos: partidos);
  }

  /// Recupera todos los partidos de un grupo consultando cada jornada publicada.
  /// Es necesario para los encuentros sin ficha individual, cuyo número de
  /// jornada solo puede conocerse desde el calendario federativo de cada jornada.
  Future<DatosCalendario> obtenerCalendarioGrupoCompleto({
    required String idCompeticion,
    required String genero,
    required String fase,
    required String grupo,
  }) async {
    final base = await obtenerCalendarioGrupo(
      idCompeticion: idCompeticion,
      genero: genero,
      fase: fase,
      grupo: grupo,
      jornada: '--',
    );

    final jornadas = base.jornadas;
    if (jornadas.isEmpty) return base;

    final partidosPorJornada = <PartidoCalendario>[];
    for (var inicio = 0; inicio < jornadas.length; inicio += 4) {
      final lote = jornadas.skip(inicio).take(4).toList();
      final resultados = await Future.wait(
        lote.map((jornada) async {
          try {
            return await obtenerCalendarioGrupo(
              idCompeticion: idCompeticion,
              genero: genero,
              fase: fase,
              grupo: grupo,
              jornada: jornada.valor,
            );
          } catch (_) {
            return const DatosCalendario(jornadas: [], partidos: []);
          }
        }),
      );

      for (var i = 0; i < resultados.length; i++) {
        final jornada = lote[i];
        for (final partido in resultados[i].partidos) {
          partidosPorJornada.add(
            PartidoCalendario(
              local: partido.local,
              visitante: partido.visitante,
              jornada: jornada.nombre,
              fecha: partido.fecha,
              hora: partido.hora,
              sede: partido.sede,
              tandas: partido.tandas,
              resultado: partido.resultado,
              detalle: partido.detalle,
              urlAlineaciones: partido.urlAlineaciones,
              urlResultado: partido.urlResultado,
              resultadoProvisional: partido.resultadoProvisional,
              resultadoValidado: partido.resultadoValidado,
            ),
          );
        }
      }
    }

    return DatosCalendario(
      jornadas: jornadas,
      partidos: partidosPorJornada.isNotEmpty ? partidosPorJornada : base.partidos,
    );
  }

  int _leerNumero(String texto) {
    final limpio = texto.trim().replaceAll(RegExp(r'[^0-9-]'), '');
    return int.tryParse(limpio) ?? 0;
  }

  String _normalizarEncabezadoClasificacion(String texto) {
    return texto
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('\u00a0', '');
  }

  List<EquipoClasificacion> _leerClasificacion(dynamic documento) {
    final tablas = documento.querySelectorAll('table');

    for (final tabla in tablas) {
      // En la web de la Federación hay etiquetas <br> dentro de los
      // encabezados. No dependemos de que el parser inserte espacios al
      // convertirlas a texto: normalizamos cada celda del encabezado.
      final encabezados = <String>[];
      for (final fila in tabla.querySelectorAll('tr')) {
        for (final celda in fila.querySelectorAll('th, td')) {
          encabezados.add(_normalizarEncabezadoClasificacion(celda.text));
        }
      }
      final tieneEnfrentamientos = encabezados.any(
        (texto) => texto.contains('enfrentamientosdisputados'),
      );
      final tienePuntos = encabezados.any(
        (texto) => texto.contains('puntosganados'),
      );
      if (!tieneEnfrentamientos || !tienePuntos) continue;

      final equipos = <EquipoClasificacion>[];
      for (final fila in tabla.querySelectorAll('tr')) {
        final celdas = fila.querySelectorAll('td');
        // La tabla oficial tiene 12 columnas: posición, equipo y diez
        // estadísticas. Comprobamos la estructura completa antes de leerla.
        if (celdas.length < 12) continue;

        final posicion = _leerNumero(celdas[0].text);
        final nombre = celdas[1].text.trim();
        if (posicion <= 0 || nombre.isEmpty) continue;

        equipos.add(
          EquipoClasificacion(
            nombre: nombre,
            posicion: posicion,
            enfrentamientosDisputados: _leerNumero(celdas[2].text),
            puntosGanados: _leerNumero(celdas[3].text),
            partidosDisputados: _leerNumero(celdas[4].text),
            partidosGanados: _leerNumero(celdas[5].text),
            setsFavor: _leerNumero(celdas[6].text),
            setsContra: _leerNumero(celdas[7].text),
            juegosFavor: _leerNumero(celdas[9].text),
            juegosContra: _leerNumero(celdas[10].text),
          ),
        );
      }
      if (equipos.isNotEmpty) return equipos;
    }
    return [];
  }

  List<String> _leerNombresEquipos(dynamic documento) {
    // Evitamos where/map sobre resultados dinámicos del parser HTML.
    // Así el predicado siempre devuelve bool en tiempo de ejecución.
    final nombresUnicos = <String>{};
    for (final celda in documento.querySelectorAll('td.estiloequipos')) {
      final String nombre = celda.text.trim().toString();
      final String nombreNormalizado = _normalizar(nombre);
      // La tabla original incluye un encabezado que no es un equipo.
      if (nombre.isNotEmpty && nombreNormalizado != 'localvisitante') {
        nombresUnicos.add(nombre);
      }
    }
    final nombres = nombresUnicos.toList();
    nombres.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return nombres;
  }

  /// Descarga y analiza la página una sola vez para obtener ambos datos.
  /// Si aún no hay clasificación oficial, los nombres sirven para la provisional.
  Future<DatosClasificacionGrupo> obtenerDatosGrupo({
    required String idCompeticion,
    required String genero,
    required String fase,
    required String grupo,
  }) async {
    final uri = _uriCalendario(
      idCompeticion: idCompeticion,
      genero: genero,
      fase: fase,
      grupo: grupo,
    );
    final html = await _obtenerHtml(uri);
    final documento = html_parser.parse(html);
    final resultado = _leerClasificacion(documento);
    final nombres = _leerNombresEquipos(documento);

    return DatosClasificacionGrupo(
      clasificacion: resultado,
      nombresEquipos: nombres,
    );
  }

  Future<List<EquipoClasificacionEnGrupo>> obtenerClasificacionCategoria({
    required String idCompeticion,
    required String genero,
    required String fase,
    required List<GrupoCompeticion> grupos,
    required bool ordenarPorPuesto,
  }) async {
    final datosPorGrupo = await Future.wait(
      grupos.map(
        (grupo) => obtenerDatosGrupo(
          idCompeticion: idCompeticion,
          genero: genero,
          fase: fase,
          grupo: grupo.valor,
        ),
      ),
    );
    final calendariosPorGrupo = await Future.wait(
      grupos.map(
        (grupo) => obtenerCalendarioGrupo(
          idCompeticion: idCompeticion,
          genero: genero,
          fase: fase,
          grupo: grupo.valor,
          jornada: '--',
        ),
      ),
    );
    final clasificacion = <EquipoClasificacionEnGrupo>[];

    for (var indice = 0; indice < grupos.length; indice++) {
      final datos = datosPorGrupo[indice];
      // La clasificación agregada se calcula aquí con las posiciones y
      // estadísticas de cada grupo; nunca se busca una tabla general oficial.
      // Si la tabla de un grupo todavía no se puede leer, conservamos sus
      // equipos del calendario como provisionales en vez de bloquear General.
      final equiposGrupo = datos.clasificacion.isNotEmpty
          ? datos.clasificacion
          : crearClasificacionProvisional(datos.nombresEquipos);
      final nombresIncluidos = equiposGrupo
          .map((equipo) => _normalizar(equipo.nombre))
          .toSet();
      final nombresDelCalendario = <String>[
        ...datos.nombresEquipos,
        for (final partido in calendariosPorGrupo[indice].partidos) ...[
          partido.local,
          partido.visitante,
        ],
      ];
      var siguientePosicion =
          equiposGrupo.fold<int>(
            0,
            (maximo, equipo) =>
                equipo.posicion > maximo ? equipo.posicion : maximo,
          ) +
          1;
      for (final nombre in nombresDelCalendario) {
        final nombreLimpio = nombre.trim();
        final nombreNormalizado = _normalizar(nombreLimpio);
        if (nombreNormalizado.isEmpty ||
            nombreNormalizado == 'localvisitante' ||
            !nombresIncluidos.add(nombreNormalizado)) {
          continue;
        }
        equiposGrupo.add(
          EquipoClasificacion.provisional(nombreLimpio, siguientePosicion++),
        );
      }
      clasificacion.addAll(
        equiposGrupo.map((equipo) {
          final enfrentamientosGanados = calendariosPorGrupo[indice].partidos
              .where((partido) {
                final marcador = RegExp(r'^\s*(\d+)\s*[-:]\s*(\d+)\s*$')
                    .firstMatch(partido.resultado);
                if (marcador == null) return false;
                final esLocal =
                    _normalizar(partido.local) == _normalizar(equipo.nombre);
                final esVisitante =
                    _normalizar(partido.visitante) ==
                    _normalizar(equipo.nombre);
                if (!esLocal && !esVisitante) return false;
                final golesLocales = int.parse(marcador.group(1)!);
                final golesVisitantes = int.parse(marcador.group(2)!);
                return esLocal
                    ? golesLocales > golesVisitantes
                    : golesVisitantes > golesLocales;
              })
              .length;
          return EquipoClasificacionEnGrupo(
            grupo: grupos[indice],
            equipo: equipo,
            enfrentamientosGanados: enfrentamientosGanados,
          );
        }),
      );
    }

    int compararPorcentaje(
      int numeradorA,
      int denominadorA,
      int numeradorB,
      int denominadorB,
    ) {
      if (denominadorA == 0 && denominadorB == 0) return 0;
      if (denominadorA == 0) return 1;
      if (denominadorB == 0) return -1;
      return (numeradorB * denominadorA).compareTo(numeradorA * denominadorB);
    }

    clasificacion.sort((a, b) {
      final equipoA = a.equipo;
      final equipoB = b.equipo;
      if (ordenarPorPuesto) {
        final comparacionPuesto = equipoA.posicion.compareTo(equipoB.posicion);
        if (comparacionPuesto != 0) return comparacionPuesto;
      }
      var comparacion = compararPorcentaje(
        a.enfrentamientosGanados,
        equipoA.enfrentamientosDisputados,
        b.enfrentamientosGanados,
        equipoB.enfrentamientosDisputados,
      );
      if (comparacion != 0) return comparacion;

      comparacion = compararPorcentaje(
        equipoA.partidosGanados,
        equipoA.partidosDisputados,
        equipoB.partidosGanados,
        equipoB.partidosDisputados,
      );
      if (comparacion != 0) return comparacion;

      final totalSetsA = equipoA.setsFavor + equipoA.setsContra;
      final totalSetsB = equipoB.setsFavor + equipoB.setsContra;
      comparacion = compararPorcentaje(
        equipoA.averageSets,
        totalSetsA,
        equipoB.averageSets,
        totalSetsB,
      );
      if (comparacion != 0) return comparacion;

      final totalJuegosA = equipoA.juegosFavor + equipoA.juegosContra;
      final totalJuegosB = equipoB.juegosFavor + equipoB.juegosContra;
      comparacion = compararPorcentaje(
        equipoA.averageJuegos,
        totalJuegosA,
        equipoB.averageJuegos,
        totalJuegosB,
      );
      if (comparacion != 0) return comparacion;

      comparacion = compararPorcentaje(
        equipoA.setsFavor,
        totalSetsA,
        equipoB.setsFavor,
        totalSetsB,
      );
      if (comparacion != 0) return comparacion;

      comparacion = compararPorcentaje(
        equipoA.juegosFavor,
        totalJuegosA,
        equipoB.juegosFavor,
        totalJuegosB,
      );
      if (comparacion != 0) return comparacion;

      return equipoA.nombre.toLowerCase().compareTo(
        equipoB.nombre.toLowerCase(),
      );
    });

    return clasificacion;
  }

  Future<List<EquipoClasificacion>> obtenerClasificacion({
    required String idCompeticion,
    required String genero,
    required String fase,
    required String grupo,
  }) async {
    final datos = await obtenerDatosGrupo(
      idCompeticion: idCompeticion,
      genero: genero,
      fase: fase,
      grupo: grupo,
    );
    return datos.clasificacion;
  }

  Future<List<String>> obtenerNombresEquiposGrupo({
    required String idCompeticion,
    required String genero,
    required String fase,
    required String grupo,
  }) async {
    final datos = await obtenerDatosGrupo(
      idCompeticion: idCompeticion,
      genero: genero,
      fase: fase,
      grupo: grupo,
    );
    return datos.nombresEquipos;
  }

  Future<List<GrupoCompeticion>> obtenerGrupos({
    required String idCompeticion,
    required String genero,
    required String fase,
  }) async {
    final uri = Uri.https(_dominioCalendario, '/Liga_Calendario', {
      'id': idCompeticion,
      'genero': genero,
      'fase': fase,
      'grupo': '-',
      'jornada': '--',
    });
    final html = await _obtenerHtml(
      uri,
      cacheDuracion: const Duration(minutes: 5),
    );
    final documento = html_parser.parse(html);
    final selectorGrupo = documento.querySelector('#grupo');

    if (selectorGrupo == null) {
      throw Exception('No se encontró el selector de grupos');
    }

    final grupos = <GrupoCompeticion>[];
    for (final opcion in selectorGrupo.querySelectorAll('option')) {
      final String valor = (opcion.attributes['value'] ?? '-').toString();
      if (valor != '-' && valor.isNotEmpty) {
        grupos.add(
          GrupoCompeticion(nombre: opcion.text.trim().toString(), valor: valor),
        );
      }
    }
    return grupos;
  }

  Future<List<GrupoCompeticion>> obtenerFases({
    required String idCompeticion,
    required String genero,
  }) async {
    final uri = Uri.https(_dominioCalendario, '/Liga_Calendario', {
      'id': idCompeticion,
      'genero': genero,
      'fase': '0',
      'grupo': '-',
      'jornada': '--',
    });
    final html = await _obtenerHtml(
      uri,
      cacheDuracion: const Duration(minutes: 5),
    );
    final documento = html_parser.parse(html);
    final selectorFase = documento.querySelector('#fase');

    if (selectorFase == null) {
      throw Exception('No se encontró el selector de fases');
    }

    final fases = <GrupoCompeticion>[];
    for (final opcion in selectorFase.querySelectorAll('option')) {
      final String valor = (opcion.attributes['value'] ?? '0').toString();
      if (valor != '0' && valor != '-') {
        fases.add(
          GrupoCompeticion(nombre: opcion.text.trim().toString(), valor: valor),
        );
      }
    }
    return fases;
  }

  /// Devuelve las actas oficiales del equipo para el último fin de semana
  /// computable. Solo considera filas del calendario cuya fecha sea viernes
  /// desde las 20:00 hasta el domingo a las 22:00 y que enlacen a Liga_Resultado.
  Future<List<String>> obtenerUrlsResultadosEquipoFinDeSemana({
    required String idCompeticion,
    required String genero,
    required String fase,
    required String grupo,
    required String nombreEquipo,
    DateTime? ahora,
  }) async {
    final momento = ahora ?? DateTime.now();
    // Los puntos se muestran de lunes 00:00 a miércoles 00:00.
    if (momento.weekday < DateTime.monday ||
        momento.weekday > DateTime.tuesday ||
        (momento.weekday == DateTime.tuesday && (momento.hour > 23))) {
      return [];
    }

    final diasDesdeViernes = (momento.weekday - DateTime.friday + 7) % 7;
    final viernes = DateTime(
      momento.year,
      momento.month,
      momento.day,
    ).subtract(Duration(days: diasDesdeViernes));
    final inicio = DateTime(viernes.year, viernes.month, viernes.day, 20);
    final fin = inicio.add(const Duration(days: 2, hours: 2));

    final uri = _uriCalendario(
      idCompeticion: idCompeticion,
      genero: genero,
      fase: fase,
      grupo: grupo,
    );
    final html = await _obtenerHtml(
      uri,
      cacheDuracion: const Duration(minutes: 2),
    );
    final documento = html_parser.parse(html);
    final equipoNormalizado = _normalizar(nombreEquipo);
    final urls = <String>{};

    for (final enlace in documento.querySelectorAll(
      'a[href*="Liga_Resultado"]',
    )) {
      var fila = enlace.parent;
      while (fila != null && fila.localName != 'tr') {
        fila = fila.parent;
      }
      if (fila == null) continue;
      final textoFila = fila.text.trim();
      if (_normalizar(textoFila).contains(equipoNormalizado) == false) continue;

      final fecha = _leerFechaCalendario(textoFila);
      if (fecha == null) continue;
      // Si el calendario no incluye hora, la fecha se interpreta como el día
      // del encuentro; solo se aceptan viernes, sábado o domingo del intervalo.
      final fechaDia = DateTime(fecha.year, fecha.month, fecha.day);
      if (fechaDia.isBefore(DateTime(inicio.year, inicio.month, inicio.day)) ||
          fechaDia.isAfter(DateTime(fin.year, fin.month, fin.day))) {
        continue;
      }

      final href = enlace.attributes['href'];
      if (href == null || href.trim().isEmpty) continue;
      urls.add(uri.resolve(href).toString());
    }
    return urls.toList();
  }

  DateTime? _leerFechaCalendario(String texto) {
    final match = RegExp(r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{4})\b')
        .firstMatch(texto);
    if (match == null) return null;
    final dia = int.tryParse(match.group(1)!);
    final mes = int.tryParse(match.group(2)!);
    final anio = int.tryParse(match.group(3)!);
    if (dia == null || mes == null || anio == null) return null;
    try {
      final fecha = DateTime(anio, mes, dia);
      if (fecha.year != anio || fecha.month != mes || fecha.day != dia) {
        return null;
      }
      return fecha;
    } catch (_) {
      return null;
    }
  }

  /// Lee la ficha completa desde Liga_Resultado. El calendario únicamente
  /// proporciona el enlace para llegar aquí; los datos mostrados en la ficha
  /// se intentan recuperar de esta página.
  Future<DatosFichaPartidoFederativo> obtenerFichaPartido(String urlResultado) async {
    final uri = Uri.parse(urlResultado);
    if (uri.host != _dominioCalendario &&
        uri.host != 'federacioncantabradepadel.com') {
      throw ArgumentError('La URL no pertenece a la Federación Cántabra de Pádel.');
    }
    if (!uri.path.toLowerCase().contains('liga_resultado')) {
      throw ArgumentError('La ficha debe abrirse desde un enlace Liga_Resultado.');
    }

    final html = await _obtenerHtml(uri, cacheDuracion: const Duration(minutes: 2));
    final doc = html_parser.parse(html);

    // La Federación publica los datos generales en filas con etiquetas e inputs
    // deshabilitados. Leer esos campos evita confundir el primer marcador de
    // una pareja con el marcador global.
    final camposOrdenados = <({String etiqueta, String valor})>[];
    for (final input in doc.querySelectorAll('input')) {
      final valor = (input.attributes['value'] ?? '').trim();
      if (valor.isEmpty) continue;
      final celda = input.parent;
      final etiqueta = (celda?.text ?? '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .replaceAll(valor, '')
          .trim()
          .replaceAll(RegExp(r'[:：]$'), '')
          .toLowerCase();
      if (etiqueta.isEmpty) continue;
      camposOrdenados.add((etiqueta: etiqueta, valor: valor));
    }

    String campoQueEmpieza(String prefijo) {
      for (final item in camposOrdenados) {
        if (item.etiqueta.startsWith(prefijo.toLowerCase())) return item.valor;
      }
      return '';
    }

    final jornada = campoQueEmpieza('jornada');
    final fechaYHora = campoQueEmpieza('fecha eliminatoria');
    final fechaHoraMatch = RegExp(r'^(.*?)\s+-\s+(\d{1,2}:\d{2})\s*$')
        .firstMatch(fechaYHora);
    final fecha = (fechaHoraMatch?.group(1) ?? fechaYHora).trim();
    final hora = (fechaHoraMatch?.group(2) ?? '').trim();
    final sede = campoQueEmpieza('lugar');
    final tandas = campoQueEmpieza('orden de las tandas');
    final local = campoQueEmpieza('local');
    final visitante = campoQueEmpieza('visitante');

    // La fila resumen contiene seis inputs en este orden: juegos local, sets
    // local, partidos local, partidos visitante, sets visitante, juegos visitante.
    // El marcador global es la tercera y cuarta cifra de esa fila.
    String resultadoGlobal = '';
    for (final fila in doc.querySelectorAll('div.row.mBtm-20')) {
      final etiquetas = fila.querySelectorAll('input').map((input) {
        final valor = (input.attributes['value'] ?? '').trim();
        return (input.parent?.text ?? '').replaceAll(RegExp(r'\s+'), ' ')
            .replaceAll(valor, '').trim().toLowerCase();
      }).toList();
      final valores = fila.querySelectorAll('input')
          .map((input) => (input.attributes['value'] ?? '').trim()).toList();
      if (valores.length == 6 &&
          etiquetas.any((e) => e.startsWith('juegos ganados')) &&
          etiquetas.any((e) => e.startsWith('sets ganados')) &&
          etiquetas.where((e) => e.startsWith('partidos ganados')).length == 2) {
        final localGanados = int.tryParse(valores[2]);
        final visitanteGanados = int.tryParse(valores[3]);
        if (localGanados != null && visitanteGanados != null) {
          resultadoGlobal = '$localGanados - $visitanteGanados';
        }
        break;
      }
    }

    List<PartidoIndividualFederativo> individual;
    try {
      individual = await obtenerResultadoPartido(uri.toString());
    } catch (_) {
      // Un partido sin alineaciones o con la tabla aún no publicada debe
      // seguir mostrando sus datos generales, sin fabricar enfrentamientos.
      individual = <PartidoIndividualFederativo>[];
    }
    // No buscamos el estado en todo el texto de la página: puede aparecer
    // en menús, avisos o enlaces ajenos al partido. Solo aceptamos etiquetas
    // cuyo contenido sea exactamente uno de los estados conocidos.
    const estadosReconocidos = {
      'sin validar': 'SIN VALIDAR',
      'no validado': 'SIN VALIDAR',
      'en juego': 'EN JUEGO',
      'pendiente': 'PENDIENTE',
      'finalizado': 'FINALIZADO',
      'finalitzat': 'FINALIZADO',
    };
    String estado = '';
    final posiblesEstados = <dynamic>[
      ...doc.querySelectorAll('.estado, .status, .badge, .label, h4, h5, h6, strong'),
    ];
    for (final elemento in posiblesEstados) {
      final candidato = (elemento.text as String)
          .replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();
      final encontrado = estadosReconocidos[candidato];
      if (encontrado != null) {
        estado = encontrado;
        break;
      }
    }
    // El calendario y la ficha pueden marcar el resultado con clases CSS
    // aunque no exista una etiqueta de texto "FINALIZADO".
    final clasesDeEstado = doc
        .querySelectorAll('[class]')
        .map((elemento) => elemento.attributes['class'] ?? '')
        .join(' ')
        .toLowerCase();
    final textoDeEstado = doc.body?.text.toLowerCase() ?? '';
    final marcadoComoNoValidado =
        RegExp(r'\bsinvalidar\b|\bsin[- ]validar\b|\bno validado\b')
            .hasMatch(clasesDeEstado) ||
        RegExp(r'\bsinvalidar\b|\bsin[- ]validar\b|\bno validado\b')
            .hasMatch(textoDeEstado);
    final marcadoComoCerrado =
        RegExp(r'\bcerrados?\b|\bvalidado\b|\bvalidada\b')
            .hasMatch(clasesDeEstado) ||
        RegExp(r'\bfinalizado\b|\bfinalizada\b')
            .hasMatch(textoDeEstado);

    if (marcadoComoNoValidado) {
      estado = 'SIN VALIDAR';
    } else if (estado.isEmpty && marcadoComoCerrado) {
      estado = 'FINALIZADO';
    }
    final validado = estado == 'FINALIZADO' && !marcadoComoNoValidado;

    return DatosFichaPartidoFederativo(
      partidosIndividuales: individual,
      local: local,
      visitante: visitante,
      jornada: jornada,
      fecha: fecha,
      hora: hora,
      sede: sede,
      tandas: tandas,
      resultadoGlobal: resultadoGlobal,
      resultadoValidado: validado,
      estadoPublicado: estado,
    );
  }

  /// Descarga el resultado público de un enfrentamiento y extrae los partidos
  /// individuales. En la tabla de la Federación, cada partido ocupa dos filas:
  /// la primera contiene las columnas generales y el primer jugador; la segunda
  /// contiene los puntos y nombres de los segundos jugadores.
  Future<List<PartidoIndividualFederativo>> obtenerResultadoPartido(
    String urlResultado,
  ) async {
    final uri = Uri.parse(urlResultado);
    if (uri.host != _dominioCalendario &&
        uri.host != 'federacioncantabradepadel.com') {
      throw ArgumentError(
        'La URL no pertenece a la Federación Cántabra de Pádel.',
      );
    }

    final html = await _obtenerHtml(
      uri,
      cacheDuracion: const Duration(minutes: 10),
    );
    final documento = html_parser.parse(html);

    for (final tabla in documento.querySelectorAll('table')) {
      final cabecera = tabla.text.toLowerCase().replaceAll(
        RegExp(r'[^a-záéíóúüñ0-9]+'),
        ' ',
      );
      if (!cabecera.contains('jugadores local') ||
          !cabecera.contains('jugadores visitante')) {
        continue;
      }

      final filas = tabla.querySelectorAll('tr');
      final resultados = <PartidoIndividualFederativo>[];

      for (var i = 0; i < filas.length; i++) {
        final celdas = filas[i].querySelectorAll('td');
        // La fila principal tiene las 10 columnas. Las filas de continuación
        // tienen cuatro celdas y corresponden al segundo jugador de la pareja.
        if (celdas.length != 10) continue;

        final numero = _leerNumero(celdas[0].text);
        if (numero <= 0 || i + 1 >= filas.length) continue;

        final segundaFila = filas[i + 1].querySelectorAll('td');
        if (segundaFila.length != 4) continue;

        final puntosLocal1 = _leerNumero(celdas[2].text);
        final nombreLocal1 = _leerLineasCelda(celdas[3]).join(' ').trim();
        final setsLocal = _leerNumero(celdas[4].text);
        // La Federación puede representar los sets mediante varios nodos HTML
        // dentro de una misma celda, no siempre separados por <br>. Extraemos
        // todos los marcadores directamente del texto completo para no perder
        // el segundo o tercer set.
        final parciales = RegExp(r'\d+\s*/\s*\d+')
            .allMatches(celdas[5].text)
            .map((match) => match.group(0)!.replaceAll(RegExp(r'\s+'), ''))
            .where((parcial) {
              final marcador = RegExp(r'(\d+)/(\d+)').firstMatch(parcial);
              return marcador != null &&
                  int.parse(marcador.group(1)!) + int.parse(marcador.group(2)!) > 0;
            }).toList();
        final setsVisitante = _leerNumero(celdas[6].text);
        final nombreVisitante1 = _leerLineasCelda(celdas[7]).join(' ').trim();
        final puntosVisitante1 = _leerNumero(celdas[8].text);

        final puntosLocal2 = _leerNumero(segundaFila[0].text);
        final nombreLocal2 = _leerLineasCelda(segundaFila[1]).join(' ').trim();
        final nombreVisitante2 = _leerLineasCelda(segundaFila[2])
            .join(' ')
            .trim();
        final puntosVisitante2 = _leerNumero(segundaFila[3].text);

        if (nombreLocal1.isEmpty ||
            nombreLocal2.isEmpty ||
            nombreVisitante1.isEmpty ||
            nombreVisitante2.isEmpty) {
          continue;
        }

        resultados.add(
          PartidoIndividualFederativo(
            numeroPartido: numero,
            jugadoresLocales: [
              JugadorResultadoFederativo(
                nombre: nombreLocal1,
                puntosFederacion: puntosLocal1,
              ),
              JugadorResultadoFederativo(
                nombre: nombreLocal2,
                puntosFederacion: puntosLocal2,
              ),
            ],
            jugadoresVisitantes: [
              JugadorResultadoFederativo(
                nombre: nombreVisitante1,
                puntosFederacion: puntosVisitante1,
              ),
              JugadorResultadoFederativo(
                nombre: nombreVisitante2,
                puntosFederacion: puntosVisitante2,
              ),
            ],
            setsLocales: setsLocal,
            setsVisitantes: setsVisitante,
            parciales: parciales,
            gananLocales: setsLocal > setsVisitante,
          ),
        );
      }

      if (resultados.isNotEmpty) return resultados;
    }

    throw Exception(
      'No se encontraron partidos individuales en Liga_Resultado. '
      'Puede que la Federación haya cambiado el formato de la página.',
    );
  }

  List<String> _leerLineasCelda(dynamic celda) {
    final html = celda.innerHtml.replaceAll(
      RegExp(r'<br\s*/?>', caseSensitive: false),
      '\n',
    );
    final texto = html_parser.parseFragment(html).text ?? '';
    return texto
        .split(RegExp(r'[\r\n]+'))
        .map((linea) => linea.trim())
        .where((linea) => linea.isNotEmpty)
        .toList();
  }
}

class JugadorResultadoFederativo {
  final String nombre;
  final int puntosFederacion;

  const JugadorResultadoFederativo({
    required this.nombre,
    required this.puntosFederacion,
  });
}

class PartidoIndividualFederativo {
  final int numeroPartido;
  final List<JugadorResultadoFederativo> jugadoresLocales;
  final List<JugadorResultadoFederativo> jugadoresVisitantes;
  final int setsLocales;
  final int setsVisitantes;
  final List<String> parciales;
  final bool gananLocales;

  const PartidoIndividualFederativo({
    required this.numeroPartido,
    required this.jugadoresLocales,
    required this.jugadoresVisitantes,
    required this.setsLocales,
    required this.setsVisitantes,
    required this.parciales,
    required this.gananLocales,
  });
}

class DatosClasificacionGrupo {
  final List<EquipoClasificacion> clasificacion;
  final List<String> nombresEquipos;

  const DatosClasificacionGrupo({
    required this.clasificacion,
    required this.nombresEquipos,
  });
}

