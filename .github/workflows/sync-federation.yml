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
  var recordsRead = 0;
  var recordsCreated = 0;
  var recordsUpdated = 0;
  final errors = <String>[];

  try {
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
        try {
          final phases = await service.obtenerFases(idCompeticion: id, genero: gender);
          for (final phase in phases) {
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

            for (final group in groups) {
              final key = '$id|$gender|${phase.valor}|${group.valor}';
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
                stdout.writeln('OK ${competition.nombre} $gender ${phase.nombre} ${group.nombre}: ${classification.clasificacion.length} equipos, ${calendar.partidos.length} partidos');
              } catch (e) {
                errors.add('$key: $e');
                stderr.writeln('ERROR $key: $e');
              }
            }
          }
        } catch (e) {
          errors.add('${competition.nombre}/$gender: $e');
          stderr.writeln('ERROR ${competition.nombre}/$gender: $e');
        }
      }
    }

    final finishedAt = DateTime.now().toUtc().toIso8601String();
    final status = errors.isEmpty ? 'ok' : (recordsUpdated > 0 ? 'partial' : 'error');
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
  }
}
