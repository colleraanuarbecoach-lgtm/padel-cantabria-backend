import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import '../lib/federacion_service.dart';

const _userAgent = 'PadelCantabriaGitHubSync/1.0';

Map<String, dynamic> _equipoJson(EquipoClasificacion e) => {
  'nombre': e.nombre,
  'posicion': e.posicion,
  'enfrentamientosDisputados': e.enfrentamientosDisputados,
  'puntosGanados': e.puntosGanados,
  'partidosDisputados': e.partidosDisputados,
  'partidosGanados': e.partidosGanados,
  'setsFavor': e.setsFavor,
  'setsContra': e.setsContra,
  'juegosFavor': e.juegosFavor,
  'juegosContra': e.juegosContra,
  'averageSets': e.averageSets,
  'averageJuegos': e.averageJuegos,
};

Map<String, dynamic> _partidoJson(PartidoCalendario p) => {
  'local': p.local,
  'visitante': p.visitante,
  'jornada': p.jornada,
  'fecha': p.fecha,
  'hora': p.hora,
  'sede': p.sede,
  'tandas': p.tandas,
  'resultado': p.resultado,
  'detalle': p.detalle,
  'urlAlineaciones': p.urlAlineaciones,
  'urlResultado': p.urlResultado,
  'resultadoProvisional': p.resultadoProvisional,
  'resultadoValidado': p.resultadoValidado,
};

Map<String, dynamic> _jugadorPlantillaJson(JugadorPlantilla j) => {
  'posicion': j.posicion, 'nombre': j.nombre, 'apellido1': j.apellido1,
  'apellido2': j.apellido2, 'puntosFederacion': j.puntosFederacion,
  'categoriaEdad': j.categoriaEdad,
};
Map<String, dynamic> _jugadorResultadoJson(JugadorResultadoFederativo j) => {
  'nombre': j.nombre, 'puntosFederacion': j.puntosFederacion,
};
Map<String, dynamic> _partidoIndividualJson(PartidoIndividualFederativo p) => {
  'numeroPartido': p.numeroPartido,
  'jugadoresLocales': p.jugadoresLocales.map(_jugadorResultadoJson).toList(),
  'jugadoresVisitantes': p.jugadoresVisitantes.map(_jugadorResultadoJson).toList(),
  'setsLocales': p.setsLocales, 'setsVisitantes': p.setsVisitantes,
  'parciales': p.parciales, 'gananLocales': p.gananLocales,
};
String _normalizarClave(String value) => value.toLowerCase()
    .replaceAll(RegExp(r'[áàä]'), 'a').replaceAll(RegExp(r'[éèë]'), 'e')
    .replaceAll(RegExp(r'[íìï]'), 'i').replaceAll(RegExp(r'[óòö]'), 'o')
    .replaceAll(RegExp(r'[úùü]'), 'u').replaceAll('ñ', 'n')
    .replaceAll(RegExp(r'[^a-z0-9 ]'), '').replaceAll(RegExp(r'\s+'), ' ').trim()
    .replaceAll(' ', '_');
String _claveFicha(String url, String equipoLocal, String equipoVisitante) {
  final uri = Uri.tryParse(url);
  final id = uri?.queryParameters['id'] ?? uri?.pathSegments.last ?? url.hashCode.toString();
  final equipos = [equipoLocal, equipoVisitante].map(_normalizarClave).toList()..sort();
  return 'match|$id|${equipos[0]}|${equipos[1]}';
}


String _claveHistoricoJugador(String url, String genero) {
  final uri = Uri.tryParse(url);
  final id = (uri?.queryParameters['id'] ??
      (uri?.pathSegments.isNotEmpty == true ? uri!.pathSegments.last : '')).trim();
  if (id.isEmpty) {
    throw StateError('La ficha del jugador no contiene un identificador estable: $url');
  }
  return 'player_history|${genero.toUpperCase().startsWith('F') ? 'F' : 'M'}|$id';
}

Map<String, dynamic> _historicoJugadorJson(DatosRankingLigaJugador d) => {
  'posicion': d.posicion,
  'puntos': d.puntos,
  'variacionTemporada': d.variacionTemporada,
  'equipoFederacion': d.equipoFederacion,
  'historico': d.historico.map((f) => {
    'fecha': f.fecha,
    'jornada': f.jornada,
    'equipoRival': f.equipoRival,
    'pareja': f.pareja,
    'rivales': f.rivales,
    'resultado': f.resultado,
    'categoria': f.categoria,
    'gana': f.gana,
    'resultadoValido': f.resultadoValido,
    'setsFavor': f.setsFavor,
    'setsContra': f.setsContra,
    'juegosFavor': f.juegosFavor,
    'juegosContra': f.juegosContra,
  }).toList(),
};

Future<void> _post({
  required Uri uri,
  required String apiKey,
  required Map<String, dynamic> body,
}) async {
  final response = await http.post(
    uri,
    headers: {
      HttpHeaders.contentTypeHeader: 'application/json',
      HttpHeaders.authorizationHeader: 'Bearer $apiKey',
      HttpHeaders.userAgentHeader: _userAgent,
    },
    body: jsonEncode(body),
  ).timeout(const Duration(seconds: 45));
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw Exception('API ${response.statusCode}: ${response.body}');
  }
  final decoded = jsonDecode(response.body);
  if (decoded is Map && decoded['error'] != null) {
    throw Exception('API: ${decoded['error']}');
  }
}

Future<void> _enviarHeartbeat({
  required Uri base,
  required String apiKey,
  required String runId,
  required String stage,
  String status = 'running',
}) async {
  await _post(
    uri: base.resolve('internal/v1/sync-heartbeat'),
    apiKey: apiKey,
    body: {
      'runId': runId,
      'progressAt': DateTime.now().toUtc().toIso8601String(),
      'status': status,
      'stage': stage,
    },
  );
}

Future<void> main() async {
  final baseUrl = Platform.environment['PADEL_API_URL']?.trim();
  final apiKey = Platform.environment['SYNC_API_KEY']?.trim();
  if (baseUrl == null || baseUrl.isEmpty || apiKey == null || apiKey.isEmpty) {
    stderr.writeln('Faltan PADEL_API_URL o SYNC_API_KEY en el entorno.');
    exitCode = 2;
    return;
  }

  final base = Uri.parse(baseUrl.endsWith('/') ? baseUrl : '$baseUrl/');
  final service = FederacionService();
  final startedAt = DateTime.now().toUtc().toIso8601String();
  final runId = Platform.environment['GITHUB_RUN_ID']?.trim();
  var etapaActual = 'Arranque de sincronización';
  Timer? heartbeatTimer;
  if (runId != null && runId.isNotEmpty) {
    try {
      await _enviarHeartbeat(base: base, apiKey: apiKey, runId: runId, stage: etapaActual);
      heartbeatTimer = Timer.periodic(const Duration(minutes: 5), (_) {
        _enviarHeartbeat(base: base, apiKey: apiKey, runId: runId, stage: etapaActual)
            .catchError((Object e) => stderr.writeln('Aviso: no se pudo enviar heartbeat: $e'));
      });
    } catch (e) {
      stderr.writeln('Aviso: no se pudo registrar el heartbeat inicial: $e');
    }
  }
  var recordsRead = 0;
  var recordsCreated = 0;
  var recordsUpdated = 0;
  final errors = <String>[];
  final validationItems = <String, Map<String, String>>{};
  final rankingsPorGenero = <String, List<FilaRankingJugador>>{};

  try {
    // Rankings completos masculino y femenino en paralelo.
    // El limitador global del servicio mantiene como máximo 9 peticiones HTTP
    // simultáneas hacia la Federación, aunque estas dos tareas coincidan.
    await Future.wait([
      for (final entry in const [
        ('M', 'RANKING LIGA MASCULINO'),
        ('F', 'RANKING LIGA FEMENINO'),
      ])
        (() async {
          try {
            final rows = await service.obtenerRankingPorNombre(
              nombreRanking: entry.$2,
              modalidad: 'ABSOLUTO',
            );
            if (rows.isEmpty) {
              throw StateError('La Federación devolvió un ranking vacío; no se valida la copia.');
            }
            rankingsPorGenero[entry.$1] = rows;
            await _post(uri: base.resolve('internal/v1/data'), apiKey: apiKey, body: {
              'dataType': 'ranking',
              'dataKey': 'ranking|liga|${entry.$1}',
              'sourceUpdatedAt': DateTime.now().toUtc().toIso8601String(),
              'payload': {
                'name': entry.$2,
                'modality': 'ABSOLUTO',
                'gender': entry.$1,
                'players': rows.map((r) => {
                  'posicion': r.posicion,
                  'nombre': r.nombre,
                  'puntos': r.puntos,
                  'urlFicha': r.urlFicha,
                }).toList(),
              },
            });
            recordsRead++;
            recordsUpdated++;
            validationItems['ranking|ranking|liga|${entry.$1}'] = {
              'dataType': 'ranking', 'dataKey': 'ranking|liga|${entry.$1}',
            };
            stdout.writeln('OK ${entry.$2}: ${rows.length} jugadores');
          } catch (e) {
            errors.add('Ranking ${entry.$2}: $e');
            stderr.writeln('ERROR ranking ${entry.$2}: $e');
          }
        })(),
    ]);

    etapaActual = 'Consultando competiciones';
    final competitions = await service.obtenerLigas();
    final current = competitions.where((c) => !c.esEscolar && !c.esHistorica).toList();
    if (current.isEmpty) throw Exception('La Federación no ha devuelto competiciones de la temporada actual.');

    for (final competition in current) {
      final id = Uri.tryParse(competition.url)?.queryParameters['id'];
      if (id == null || id.isEmpty) {
        errors.add('No se pudo obtener el ID de ${competition.nombre}');
        continue;
      }
      final now = DateTime.now().toUtc().toIso8601String();
      await _post(
        uri: base.resolve('internal/v1/competition'),
        apiKey: apiKey,
        body: {
          'id': id,
          'name': competition.nombre,
          'url': competition.url,
          'dates': competition.fechas,
          'competitionType': 'senior',
          'season': competition.temporadaActual,
          'isHistorical': false,
          'updatedAt': now,
        },
      );
      recordsRead++;

      for (final gender in const ['M', 'F']) {
        etapaActual = 'Competición ${competition.nombre} / género $gender';
        try {
          final phases = await service.obtenerFases(idCompeticion: id, genero: gender);
          for (final phase in phases) {
            // La unidad de trabajo de históricos es la fase/categoría completa:
            // primero se terminan todos sus grupos, plantillas y fichas; después
            // se descargan sus históricos antes de pasar a la siguiente categoría.
            final playerTargets = <String, ({String nombre, String equipo, String genero})>{};
            final phaseWatch = Stopwatch()..start();
            List<GrupoCompeticion> groups;
            try {
              groups = await service.obtenerGrupos(
                idCompeticion: id,
                genero: gender,
                fase: phase.valor,
              );
            } catch (e) {
              errors.add('${competition.nombre}/$gender/${phase.nombre}: $e');
              continue;
            }

            // Procesar hasta 9 grupos a la vez. El limitador HTTP compartido
            // en FederacionService impide superar 9 peticiones simultáneas
            // en TODO el proceso, incluso cuando cada grupo consulta jornadas,
            // plantillas y fichas. Es una prueba controlada de mayor concurrencia.
            for (var offset = 0; offset < groups.length; offset += 9) {
              final batch = groups.skip(offset).take(9).toList();
              await Future.wait(batch.map((group) async {
              final key = '$id|$gender|${phase.valor}|${group.valor}';
              etapaActual = 'Procesando ${competition.nombre} / $gender / ${phase.nombre} / ${group.nombre}';
              final groupWatch = Stopwatch()..start();
              final groupValidationKeys = <Map<String, String>>[];
              var groupHasErrors = false;
              try {
                final classification = await service.obtenerDatosGrupo(
                  idCompeticion: id,
                  genero: gender,
                  fase: phase.valor,
                  grupo: group.valor,
                );
                final calendar = await service.obtenerCalendarioGrupoCompleto(
                  idCompeticion: id,
                  genero: gender,
                  fase: phase.valor,
                  grupo: group.valor,
                );
                if (classification.clasificacion.isEmpty ||
                    classification.nombresEquipos.isEmpty) {
                  throw StateError('La Federación devolvió una clasificación vacía o incompleta.');
                }
                if (calendar.jornadas.isEmpty && calendar.partidos.isEmpty) {
                  throw StateError('La Federación devolvió un calendario vacío; no se valida el grupo.');
                }
                final observedAt = DateTime.now().toUtc().toIso8601String();
                await _post(
                  uri: base.resolve('internal/v1/data'),
                  apiKey: apiKey,
                  body: {
                    'dataType': 'classification',
                    'dataKey': key,
                    'competitionId': id,
                    'sourceUpdatedAt': observedAt,
                    'payload': {
                      'competitionName': competition.nombre,
                      'competitionId': id,
                      'gender': gender,
                      'phase': {'name': phase.nombre, 'value': phase.valor},
                      'group': {'name': group.nombre, 'value': group.valor},
                      'teams': classification.clasificacion.map(_equipoJson).toList(),
                      'teamNames': classification.nombresEquipos,
                    },
                  },
                );
                recordsRead++;
                await _post(
                  uri: base.resolve('internal/v1/data'),
                  apiKey: apiKey,
                  body: {
                    'dataType': 'calendar',
                    'dataKey': key,
                    'competitionId': id,
                    'sourceUpdatedAt': observedAt,
                    'payload': {
                      'competitionName': competition.nombre,
                      'competitionId': id,
                      'gender': gender,
                      'phase': {'name': phase.nombre, 'value': phase.valor},
                      'group': {'name': group.nombre, 'value': group.valor},
                      'jornadas': calendar.jornadas.map((j) => {'name': j.nombre, 'value': j.valor}).toList(),
                      'matches': calendar.partidos.map(_partidoJson).toList(),
                    },
                  },
                );
                recordsRead++;
                recordsUpdated += 2;
                groupValidationKeys.addAll([
                  {'dataType': 'classification', 'dataKey': key},
                  {'dataType': 'calendar', 'dataKey': key},
                ]);

                // Plantillas y fichas: preparar todas las tareas y ejecutarlas
                // en paralelo. FederacionService aplica un límite GLOBAL de
                // 9 descargas HTTP simultáneas para no saturar la web oficial.
                final tareasDatos = <Future<void>>[];

                for (final teamName in classification.nombresEquipos) {
                  tareasDatos.add(() async {
                    try {
                      final roster = await service.obtenerPlantillaEquipo(
                        idCompeticion: id, grupo: group.valor, nombreEquipo: teamName,
                      );
                      if (roster.isEmpty) {
                        throw StateError('La Federación devolvió una plantilla vacía.');
                      }
                      final rosterKey = 'roster|$id|${group.valor}|${_normalizarClave(teamName)}';
                      await _post(uri: base.resolve('internal/v1/data'), apiKey: apiKey, body: {
                        'dataType': 'roster', 'dataKey': rosterKey, 'competitionId': id,
                        'sourceUpdatedAt': DateTime.now().toUtc().toIso8601String(),
                        'payload': {'competitionId': id, 'gender': gender, 'phase': phase.valor,
                          'group': group.valor, 'team': teamName,
                          'players': roster.map(_jugadorPlantillaJson).toList()},
                      });
                      recordsRead++;
                      recordsUpdated++;
                      groupValidationKeys.add({'dataType': 'roster', 'dataKey': rosterKey});
                      for (final jugador in roster) {
                        final nombre = jugador.nombreVisible.trim();
                        if (nombre.isEmpty) continue;
                        final targetKey = '$gender|${_normalizarClave(teamName)}|${_normalizarClave(nombre)}';
                        playerTargets.putIfAbsent(targetKey, () => (
                          nombre: nombre, equipo: teamName, genero: gender,
                        ));
                      }
                    } catch (e) {
                      groupHasErrors = true;
                      errors.add('Plantilla $key/$teamName: $e');
                    }
                  }());
                }

                // Fichas de partidos publicados: se deduplican por URL y equipos.
                final partidosConFicha = <String, PartidoCalendario>{};
                for (final partido in calendar.partidos) {
                  final urlFicha = partido.urlResultado.trim();
                  if (urlFicha.isNotEmpty && urlFicha.toLowerCase().contains('liga_resultado')) {
                    final equipos = [partido.local, partido.visitante].map(_normalizarClave).toList()..sort();
                    partidosConFicha.putIfAbsent('$urlFicha|${equipos[0]}|${equipos[1]}', () => partido);
                  }
                }

                for (final entrada in partidosConFicha.values) {
                  tareasDatos.add(() async {
                    final urlFicha = entrada.urlResultado.trim();
                    try {
                      final ficha = await service.obtenerFichaPartido(urlFicha);
                      final localEsperado = _normalizarClave(entrada.local);
                      final visitanteEsperado = _normalizarClave(entrada.visitante);
                      final localObtenido = _normalizarClave(ficha.local);
                      final visitanteObtenido = _normalizarClave(ficha.visitante);
                      final coincide = (localObtenido == localEsperado && visitanteObtenido == visitanteEsperado) ||
                          (localObtenido == visitanteEsperado && visitanteObtenido == localEsperado);
                      if (!coincide) {
                        groupHasErrors = true;
                        errors.add('Ficha descartada por equipos distintos: $urlFicha (${ficha.local} / ${ficha.visitante})');
                        return;
                      }
                      final fichaJson = {
                        'local': ficha.local, 'visitante': ficha.visitante,
                        'jornada': ficha.jornada, 'fecha': ficha.fecha, 'hora': ficha.hora,
                        'sede': ficha.sede, 'tandas': ficha.tandas,
                        'resultadoGlobal': ficha.resultadoGlobal,
                        'resultadoValidado': ficha.resultadoValidado,
                        'estadoPublicado': ficha.estadoPublicado,
                        'partidosIndividuales': ficha.partidosIndividuales.map(_partidoIndividualJson).toList(),
                      };
                      await _post(uri: base.resolve('internal/v1/data'), apiKey: apiKey, body: {
                        'dataType': 'match',
                        'dataKey': _claveFicha(urlFicha, entrada.local, entrada.visitante),
                        'competitionId': id,
                        'sourceUpdatedAt': DateTime.now().toUtc().toIso8601String(),
                        'payload': {'url': urlFicha, 'match': fichaJson},
                      });
                      recordsRead++;
                      recordsUpdated++;
                      groupValidationKeys.add({
                        'dataType': 'match',
                        'dataKey': _claveFicha(urlFicha, entrada.local, entrada.visitante),
                      });
                    } catch (e) {
                      groupHasErrors = true;
                      errors.add('Ficha partido $urlFicha: $e');
                    }
                  }());
                }

                await Future.wait(tareasDatos);
                if (!groupHasErrors) {
                  for (final item in groupValidationKeys) {
                    validationItems['${item['dataType']}|${item['dataKey']}'] = item;
                  }
                }
                groupWatch.stop();
                stdout.writeln('OK ${competition.nombre} $gender ${phase.nombre} ${group.nombre}: ${classification.clasificacion.length} equipos, ${calendar.partidos.length} partidos, ${classification.nombresEquipos.length} plantillas y ${partidosConFicha.length} fichas; procesado en ${groupWatch.elapsed.inSeconds}s');
                if (runId != null && runId.isNotEmpty) {
                  await _enviarHeartbeat(base: base, apiKey: apiKey, runId: runId, stage: 'Grupo completado: ${competition.nombre} / $gender / ${phase.nombre} / ${group.nombre}');
                }
              } catch (e) {
                groupWatch.stop();
                errors.add('$key: $e');
                stderr.writeln('ERROR $key tras ${groupWatch.elapsed.inSeconds}s: $e');
                if (runId != null && runId.isNotEmpty) {
                  try { await _enviarHeartbeat(base: base, apiKey: apiKey, runId: runId, stage: 'Grupo con error, continúa: $key'); } catch (_) {}
                }
              }
              }));
            }

            // Históricos de esta categoría/fase. Se usa el ranking precargado
            // y el servicio comparte peticiones de una misma URL para no
            // descargar dos veces fichas repetidas o candidatas homónimas.
            etapaActual = 'Históricos ${competition.nombre} / $gender / ${phase.nombre}';
            if (runId != null && runId.isNotEmpty) {
              try {
                await _enviarHeartbeat(
                  base: base, apiKey: apiKey, runId: runId,
                  stage: 'Históricos: ${competition.nombre} / $gender / ${phase.nombre} (${playerTargets.length} jugadores)',
                );
              } catch (_) {}
            }
            final targets = playerTargets.values.toList();
            var historicosCorrectos = 0;
            for (var offset = 0; offset < targets.length; offset += 9) {
              final batch = targets.skip(offset).take(9).toList();
              await Future.wait(batch.map((target) async {
                try {
                  final ranking = rankingsPorGenero[target.genero] ?? const <FilaRankingJugador>[];
                  final datos = await service.obtenerDatosRankingLigaJugador(
                    ranking: ranking,
                    nombreCompleto: target.nombre,
                    equipo: target.equipo,
                    genero: target.genero,
                  );
                  if (datos == null || datos.urlFicha.isEmpty || datos.historico.isEmpty) {
                    throw StateError('No se pudo obtener una ficha de Liga completa y verificable.');
                  }
                  if (_normalizarClave(datos.equipoFederacion) != _normalizarClave(target.equipo)) {
                    throw StateError('El equipo de la ficha (${datos.equipoFederacion}) no coincide con ${target.equipo}.');
                  }
                  final dataKey = _claveHistoricoJugador(datos.urlFicha, target.genero);
                  await _post(uri: base.resolve('internal/v1/data'), apiKey: apiKey, body: {
                    'dataType': 'player_history',
                    'dataKey': dataKey,
                    'sourceUpdatedAt': DateTime.now().toUtc().toIso8601String(),
                    'payload': _historicoJugadorJson(datos),
                  });
                  recordsRead++;
                  recordsUpdated++;
                  historicosCorrectos++;
                  validationItems['player_history|$dataKey'] = {
                    'dataType': 'player_history', 'dataKey': dataKey,
                  };
                } catch (e) {
                  errors.add('Histórico ${target.nombre} (${target.equipo}): $e');
                  stderr.writeln('ERROR histórico ${target.nombre} (${target.equipo}): $e');
                }
              }));
              if (runId != null && runId.isNotEmpty) {
                try {
                  await _enviarHeartbeat(
                    base: base, apiKey: apiKey, runId: runId,
                    stage: 'Históricos ${competition.nombre} / $gender / ${phase.nombre}: ${(offset + batch.length < targets.length ? offset + batch.length : targets.length)}/${targets.length}',
                  );
                } catch (_) {}
              }
            }
            phaseWatch.stop();
            stdout.writeln('CATEGORÍA COMPLETADA ${competition.nombre} $gender ${phase.nombre}: ${groups.length} grupos, ${targets.length} jugadores, $historicosCorrectos históricos guardados; ${phaseWatch.elapsed.inMinutes}m ${phaseWatch.elapsed.inSeconds % 60}s');
          }
        } catch (e) {
          errors.add('${competition.nombre}/$gender: $e');
          stderr.writeln('ERROR ${competition.nombre}/$gender: $e');
        }
      }
    }

    // Una sola llamada agrupada renueva validated_at únicamente para los
    // registros comprobados por completo durante esta ejecución.
    final validaciones = validationItems.values.toList();
    for (var offset = 0; offset < validaciones.length; offset += 500) {
      final batch = validaciones.skip(offset).take(500).toList();
      try {
        await _post(
          uri: base.resolve('internal/v1/validate'),
          apiKey: apiKey,
          body: {'items': batch},
        );
      } catch (e) {
        errors.add('No se pudo renovar validated_at para un lote de ${batch.length} registros: $e');
      }
    }

    final finishedAt = DateTime.now().toUtc().toIso8601String();
    final status = errors.isEmpty ? 'ok' : (recordsUpdated > 0 ? 'partial' : 'error');
    heartbeatTimer?.cancel();
    if (runId != null && runId.isNotEmpty) {
      try { await _enviarHeartbeat(base: base, apiKey: apiKey, runId: runId, stage: 'Sincronización finalizada: $status', status: 'completed'); } catch (_) {}
    }
    await _post(
      uri: base.resolve('internal/v1/sync-run'),
      apiKey: apiKey,
      body: {
        'startedAt': startedAt,
        'finishedAt': finishedAt,
        'status': status,
        'recordsRead': recordsRead,
        'recordsCreated': recordsCreated,
        'recordsUpdated': recordsUpdated,
        'errors': errors.join('\n'),
      },
    );
    if (status == 'error') exitCode = 1;
    stdout.writeln('Sincronización finalizada: $status; lecturas=$recordsRead; errores=${errors.length}');
  } catch (e, stack) {
    heartbeatTimer?.cancel();
    if (runId != null && runId.isNotEmpty) {
      try { await _enviarHeartbeat(base: base, apiKey: apiKey, runId: runId, stage: 'Fallo general: $e', status: 'error'); } catch (_) {}
    }
    stderr.writeln('Fallo general de sincronización: $e\n$stack');
    try {
      await _post(
        uri: base.resolve('internal/v1/sync-run'),
        apiKey: apiKey,
        body: {
          'startedAt': startedAt,
          'finishedAt': DateTime.now().toUtc().toIso8601String(),
          'status': 'error',
          'recordsRead': recordsRead,
          'recordsCreated': recordsCreated,
          'recordsUpdated': recordsUpdated,
          'errors': '$e',
        },
      );
    } catch (_) {}
    exitCode = 1;
  } finally {
    heartbeatTimer?.cancel();
    // Libera las conexiones HTTP y permite que Dart finalice el proceso.
    service.cerrarCliente();
  }
}
