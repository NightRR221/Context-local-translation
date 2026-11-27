import 'row_ranges.dart';
// Browser file selection, downloads and same-origin HTTP for the JS web build.
// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'ui_language.dart';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';

import 'package:flutter/material.dart';

void main() => runApp(
      MaterialApp(
        title: 'Контекст',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: const Color(0xff176452),
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xfff5f7f5),
        ),
        home: const Workspace(),
      ),
    );

const googleTranslate = 'Google Cloud Translation';
const libreTranslate = 'LibreTranslate';
bool isMachine(String id) =>
    id == googleTranslate ||
    id.startsWith('source:google:') ||
    id.startsWith('source:libre:');
const demo = 'Учебный пример';
const defaults = {
  demo: '',
  googleTranslate: '',
  'Ollama': 'qwen2.5:3b',
  'OpenAI': 'gpt-4o-mini',
  'DeepSeek': 'deepseek-flash',
  'Другой API': '',
};

Future<Map<String, dynamic>> api(String path, Map<String, dynamic> body) async {
  final req = html.HttpRequest()..open('POST', '/api/$path');
  req.setRequestHeader('Content-Type', 'application/json');
  final done = req.onLoadEnd.first;
  req.send(jsonEncode(body));
  await done;
  if (req.status == 0) throw Exception('Локальный сервер недоступен.');
  final data = jsonDecode(req.responseText!) as Map<String, dynamic>;
  if (req.status != 200) throw Exception(data['error'] ?? 'Ошибка запроса');
  return data;
}

class ApiStatus extends StatefulWidget {
  final String provider;
  final String name;
  const ApiStatus(this.provider, this.name, {super.key});
  @override
  State<ApiStatus> createState() => _ApiStatusState();
}

class _ApiStatusState extends State<ApiStatus> {
  Timer? timer;
  Map<String, dynamic>? data;
  bool failed = false;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      final status = await api('status', {'provider': widget.provider});
      if (mounted && (failed || jsonEncode(data) != jsonEncode(status))) {
        setState(() {
          data = status;
          failed = false;
        });
      }
    } catch (_) {
      if (mounted && !failed)
        setState(() {
          failed = true;
        });
    } finally {
      if (mounted) timer = Timer(const Duration(seconds: 2), refresh);
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = data;
    final active = (info?['translate'] ?? 0) > 0;
    final catalog = (info?['models'] ?? 0) > 0;
    final labels = <String>[];
    if (failed) {
      labels.add(tr('Статус недоступен'));
    } else if (info == null) {
      labels.add(tr('Проверяем статус…'));
    } else {
      final credential = info['credential'];
      if (credential != 'local')
        labels.add(tr(credential == 'saved'
            ? 'Ключ сохранён'
            : credential == 'environment'
                ? 'Ключ из окружения'
                : 'Нет сохранённого ключа'));
      labels.add(tr(active
          ? 'Идёт запрос перевода'
          : catalog
              ? 'Запрос списка моделей'
              : 'Нет активных запросов'));
      labels.add('${tr("Запросов перевода за сеанс")}: ${info["calls"] ?? 0}');
      if (info['last'] == 'error')
        labels.add(tr('Последний запрос завершился ошибкой'));
    }
    return ListTile(
        leading: Icon(active || catalog ? Icons.sync : Icons.info_outline),
        title: Text('${tr("Статус API")} · ${widget.name}'),
        subtitle: Text(labels.join(' · ')));
  }
}

class AgentRange {
  AgentRange(int start, int end)
      : first = TextEditingController(text: start.toString()),
        last = TextEditingController(text: end.toString());
  final TextEditingController first, last;
  final pending = <int>{};
  final active = <int>{};
  String message = '';
  bool get running => pending.isNotEmpty || active.isNotEmpty;
  void dispose() {
    first.dispose();
    last.dispose();
  }
}

class ApiLogs extends StatefulWidget {
  const ApiLogs({super.key});
  @override
  State<ApiLogs> createState() => _ApiLogsState();
}

class _ApiLogsState extends State<ApiLogs> {
  final cursors = <int?>[null];
  List<dynamic> rows = [];
  String scope = 'all';
  bool get local => scope == 'local';
  bool loading = false, more = false, ready = false;
  String error = '';
  Timer? timer;
  @override
  void initState() {
    super.initState();
    refresh();
    timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (cursors.length == 1) refresh();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    if (loading) return;
    setState(() => loading = true);
    try {
      final reply = await api('logs', {'before': cursors.last, 'scope': scope});
      if (!mounted) return;
      rows = reply['rows'];
      more = reply['more'];
      ready = true;
      error = '';
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> clearLogs() async {
    if (loading) return;
    setState(() => loading = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr(local ? 'Очистить историю локальных моделей?' : scope == 'api' ? 'Очистить историю API-моделей?' : 'Удалить всю историю запросов API?')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(tr('Отмена'))),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(tr('Очистить логи'))),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      await api('logs/clear', {'scope': scope});
      if (!mounted) return;
      cursors
        ..clear()
        ..add(null);
      rows = [];
      more = false;
      ready = true;
      error = '';
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void page(bool older) {
    if (older) {
      cursors.add(rows.last['id']);
    } else {
      cursors.removeLast();
    }
    rows = [];
    ready = false;
    more = false;
    refresh();
  }

  void selectScope(String selected) {
    if (loading || selected == scope) return;
    scope = selected;
    cursors..clear()..add(null);
    rows = [];
    ready = more = false;
    refresh();
  }

  String? seconds(num? ns) => ns == null ? null : (ns / 1e9).toStringAsFixed(3);
  String? generationRate(Map row) {
    final ns = row['generation_ns'] as num?;
    final tokens = row['output_tokens'] as num?;
    if (ns == null || ns <= 0 || tokens == null) return null;
    return (tokens * 1e9 / ns).toStringAsFixed(1);
  }

  String localTime(int seconds) {
    final d = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year}  ${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
  }

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.all(20), children: [
        Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(tr('История запросов перевода'),
                                style: Theme.of(context).textTheme.titleLarge),
                            OutlinedButton.icon(
                                onPressed:
                                    loading || rows.isEmpty ? null : clearLogs,
                                icon: const Icon(Icons.delete_outline),
                                label: Text(tr('Очистить логи'))),
                          ]),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, children: [
                        ChoiceChip(label: Text(tr('Все запросы')), selected: scope == 'all',
                          onSelected: loading ? null : (_) => selectScope('all')),
                        ChoiceChip(label: Text(tr('Локальные модели')), selected: local,
                          onSelected: loading ? null : (_) => selectScope('local')),
                        ChoiceChip(label: Text(tr('API-модели')), selected: scope == 'api',
                          onSelected: loading ? null : (_) => selectScope('api')),
                      ]),
                      Text(tr(
                          'Токены из ответов источников. Прочерк означает, что источник не сообщил расход.')),
                      if (loading && !ready) const LinearProgressIndicator(),
                      if (error.isNotEmpty) Text(error),
                      if (ready && rows.isEmpty)
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Text(tr(
                                'Здесь появятся запросы, отправленные при переводе.'))),
                      if (rows.isNotEmpty)
                        SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(columns: [
                              for (final title in [
                                'Время',
                                'Источник',
                                'Модель',
                                'Вход',
                                'Выход',
                                'Всего',
                                if (local) ...['Генерация, токен/с', 'Генерация, с', 'Обработка входа, с', 'Загрузка модели, с', 'Общее время, с'],
                                'Статус'
                              ])
                                DataColumn(label: Text(tr(title)))
                            ], rows: [
                              for (final row in rows)
                                DataRow(cells: [
                                  for (final value in [
                                    localTime(row['ended_at']),
                                    row['source'],
                                    row['model'],
                                    row['input_tokens'],
                                    row['output_tokens'],
                                    row['total_tokens'],
                                    if (local) ...[
                                      generationRate(row), seconds(row['generation_ns']), seconds(row['prompt_ns']),
                                      seconds(row['load_ns']), seconds(row['total_ns'])
                                    ],
                                    row['status'] == 'ok' ? 'OK' : tr('Ошибка')
                                  ])
                                    DataCell(SelectableText(
                                        value?.toString() ?? '—'))
                                ])
                            ])),
                      Wrap(children: [
                        IconButton(
                            tooltip: tr('Обновить'),
                            icon: const Icon(Icons.refresh),
                            onPressed: loading ? null : refresh),
                        if (cursors.length > 1)
                          IconButton(
                              tooltip: tr('Назад'),
                              icon: const Icon(Icons.chevron_left),
                              onPressed: loading ? null : () => page(false)),
                        if (more)
                          IconButton(
                              tooltip: tr('Далее'),
                              icon: const Icon(Icons.chevron_right),
                              onPressed: loading ? null : () => page(true)),
                      ]),
                    ]))),
      ]);
}

enum WorkspacePage { translation, settings, api, logs, appearance, updates, localModels, catalog }

class Workspace extends StatefulWidget {
  const Workspace({super.key});
  @override
  State<Workspace> createState() => _WorkspaceState();
}

class KeyDraft {
  KeyDraft(this.preset, String base, {this.sourceId, String name = ''})
      : sourceBase = TextEditingController(text: base),
        sourceName = TextEditingController(text: name);
  final String? sourceId;
  String preset;
  String suggestion = '';
  final sourceKey = TextEditingController();
  final TextEditingController sourceBase, sourceName;
  void dispose() {
    sourceKey.dispose();
    sourceBase.dispose();
    sourceName.dispose();
  }
}

class _WorkspaceState extends State<Workspace> {
  WorkspacePage pageView = WorkspacePage.translation;
  bool fullPreview = false;
  bool mirror = false;
  List<List<int>> textColumns = [];
  final mirrorCells = <(int, int), String>{};
  Future<void>? headerTask;

  Map<String, dynamic> prefs = {};
  String keyProvider = 'OpenAI';
  List<dynamic> sources = [];
  final keyDrafts = <KeyDraft>[];
  static const keyEndpoints = {
    googleTranslate: 'https://translation.googleapis.com/language/translate/v2',
    libreTranslate: 'https://libretranslate.com',
    'OpenAI': 'https://api.openai.com/v1',
    'DeepSeek': 'https://api.deepseek.com',
    'Другой API': '',
  };

  Map<String, String> get providerNames => {
        for (final p in defaults.keys)
          p: p == 'Другой API' ? customLabel : tr(p),
        for (final name in (prefs['localEngines'] ?? [])) 'local:$name': '$name · Ollama',
        for (final s in sources) s['id'] as String: s['name'] as String,
      };

  String get customLabel {
    final saved = prefs['customName'] as String? ?? '';
    final host = Uri.tryParse(prefs['customBase'] as String? ?? '')?.host ?? '';
    return saved.isNotEmpty
        ? saved
        : host.isNotEmpty
            ? host
            : tr('Другой API');
  }

  Future<void> renameProvider() async {
    final id = provider;
    var name = id == 'Другой API'
        ? prefs['customName'] as String? ?? ''
        : providerNames[id]!;
    final next = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text(tr('Название подключения')),
              content: TextFormField(
                  initialValue: name,
                  autofocus: true,
                  decoration: InputDecoration(hintText: providerNames[id]),
                  onChanged: (value) => name = value),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(tr('Отмена'))),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, name.trim()),
                    child: Text(tr('Сохранить изменения')))
              ],
            ));
    if (next == null || !mounted) return;
    await perform(() async {
      await api('provider/name', {'provider': id, 'name': next});
      if (id == 'Другой API') {
        prefs['customName'] = next;
        customName.text = next;
      } else {
        sources = (await api('sources', {}))['sources'];
      }
    });
  }

  void selectNewSource(String id) {
    if (completed.isEmpty && provider != id) {
      provider = id;
      model.text = defaults[id] ?? '';
    }
  }

  void suggestSource(KeyDraft draft, String key) {
    if (draft.sourceId != null) {
      setState(() {});
      return;
    }
    final suggested = key.trim().startsWith('sk-or-v1-')
        ? 'https://openrouter.ai/api/v1'
        : key.trim().startsWith('sk-proj-')
            ? 'https://api.openai.com/v1'
            : '';
    if (draft.sourceBase.text.isEmpty ||
        draft.sourceBase.text == draft.suggestion)
      draft.sourceBase.text = suggested;
    draft.suggestion = suggested;
    setState(() {});
  }

  void removeDraft(KeyDraft draft) {
    if (keyDrafts.remove(draft)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => draft.dispose());
    }
  }

  void clearKeyDrafts() {
    for (final draft in keyDrafts.toList()) {
      removeDraft(draft);
    }
  }

  Widget namedKeys() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, children: [
          OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: Text(tr('Добавить ключ')),
              onPressed: busy
                  ? null
                  : () => setState(() {
                        keyDrafts.add(KeyDraft(
                            keyProvider,
                            keyProvider == 'Другой API'
                                ? endpoint.text
                                : keyEndpoints[keyProvider]!));
                      })),
          if (keyDrafts.isNotEmpty)
            TextButton.icon(
              icon: const Icon(Icons.clear_all),
              label:
                  Text('${tr("Закрыть все черновики")} (${keyDrafts.length})'),
              onPressed: working ? null : () => setState(clearKeyDrafts),
            ),
        ]),
        for (final draft in keyDrafts) keyForm(draft),
        for (final s in sources)
          SizedBox(
              width: double.infinity,
              child: Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text("${s['name']} · ${s['base']}"),
                    TextButton(
                        onPressed: busy
                            ? null
                            : () => perform(() async {
                                  final reply = await api(
                                      'models', {'provider': s['id']});
                                  status =
                                      "${s['name']} · ${catalogSummary(reply)}";
                                }),
                        child: Text(tr('Проверить'))),
                    TextButton(
                        onPressed: busy ||
                                keyDrafts
                                    .any((draft) => draft.sourceId == s['id'])
                            ? null
                            : () => setState(() {
                                  final preset = isMachine(s['id'])
                                      ? (s['id'].startsWith('source:libre:')
                                          ? libreTranslate
                                          : googleTranslate)
                                      : keyEndpoints.entries
                                              .where((e) =>
                                                  e.key != libreTranslate &&
                                                  e.key != googleTranslate)
                                              .where(
                                                  (e) => e.value == s['base'])
                                              .firstOrNull
                                              ?.key ??
                                          'Другой API';
                                  keyDrafts.add(KeyDraft(preset, s['base'],
                                      sourceId: s['id'], name: s['name']));
                                }),
                        child: Text(tr('Обновить ключ'))),
                    TextButton(
                        onPressed: busy
                            ? null
                            : () async {
                                if (!await confirm(
                                    "${tr('Удалить источник')} «${s['name']}» ${tr('и его ключ')}?"))
                                  return;
                                await perform(() async {
                                  sources = (await api('sources/delete',
                                      {'id': s['id']}))['sources'];
                                  final draft = keyDrafts
                                      .where((d) => d.sourceId == s['id'])
                                      .firstOrNull;
                                  if (draft != null) removeDraft(draft);
                                  if (provider == s['id']) {
                                    provider = demo;
                                    model.clear();
                                    reset();
                                  }
                                });
                              },
                        child: Text(tr('Удалить'))),
                  ])),
      ]);
  Widget keyForm(KeyDraft draft) => Wrap(
          key: ObjectKey(draft),
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: tr('Закрыть черновик'),
              onPressed:
                  working ? null : () => setState(() => removeDraft(draft)),
            ),
            DropdownButton<String>(
                value: draft.preset,
                items: [
                  for (final key in keyEndpoints.keys)
                    DropdownMenuItem(value: key, child: Text(tr(key))),
                ],
                onChanged: busy || draft.sourceId != null
                    ? null
                    : (value) => setState(() {
                          draft.preset = value!;
                          draft.sourceBase.text = keyEndpoints[draft.preset]!;
                          draft.sourceKey.clear();
                          draft.suggestion = '';
                        })),
            Text(tr(draft.preset == googleTranslate ||
                    draft.preset == libreTranslate
                ? 'Машинный перевод текста'
                : 'Для API с поддержкой Chat Completions. Вставьте ключ и проверьте адрес получателя.')),
            SizedBox(
                width: 260,
                child: TextField(
                    controller: draft.sourceKey,
                    enabled: !busy,
                    obscureText: true,
                    enableSuggestions: false,
                    autocorrect: false,
                    onChanged: draft.preset == 'Другой API'
                        ? (value) => suggestSource(draft, value)
                        : (_) => setState(() {}),
                    decoration:
                        InputDecoration(labelText: tr('Ключ источника')))),
            SizedBox(
                width: 320,
                child: TextField(
                    controller: draft.sourceBase,
                    enabled: !busy &&
                        draft.sourceId == null &&
                        (draft.preset == 'Другой API' ||
                            draft.preset == libreTranslate),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                        labelText: tr('Базовый URL провайдера'),
                        hintText: tr('Адрес из документации API')))),
            SizedBox(
                width: 220,
                child: TextField(
                    controller: draft.sourceName,
                    enabled: !busy,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                        labelText: tr('Название'),
                        hintText:
                            Uri.tryParse(draft.sourceBase.text)?.host ?? ''))),
            if (draft.sourceKey.text.isNotEmpty &&
                draft.sourceBase.text.isEmpty)
              Text(tr(
                  'У этого ключа нет однозначного префикса. Введите URL сервиса, который его выдал.')),
            FilledButton(
                onPressed: busy ||
                        (draft.preset != libreTranslate &&
                            draft.sourceKey.text.trim().isEmpty) ||
                        draft.sourceName.text.trim().isEmpty ||
                        draft.sourceBase.text.trim().isEmpty
                    ? null
                    : () => perform(() async {
                          final reply = await api('sources/save', {
                            'protocol': draft.preset == libreTranslate
                                ? 'libre'
                                : draft.preset == googleTranslate
                                    ? 'google'
                                    : 'chat',
                            'key': draft.sourceKey.text,
                            'base': draft.sourceBase.text,
                            'name': draft.sourceName.text,
                            'id': draft.sourceId
                          });
                          sources = reply['sources'];
                          if (draft.sourceId == null)
                            selectNewSource(reply['savedId']);
                          removeDraft(draft);
                          status = tr(
                              'Источник сохранён. Его можно выбрать в списке провайдеров.');
                        }),
                child: Text(draft.sourceId == null
                    ? tr('Сохранить ключ')
                    : tr('Сохранить изменения'))),
          ]);

  final secret = TextEditingController();
  final endpoint = TextEditingController();
  final customName = TextEditingController();
  final promptDrafts = <(String, String), String>{};
  (String, String) get promptModel => (provider, model.text.trim());
  String get prompt => promptDrafts[promptModel] ?? '';

  Future<void> settingsRequest(String path, Map<String, dynamic> payload) =>
      perform(() async {
        prefs = await api(path, payload);
        if (payload['provider'] == 'Другой API' &&
            (payload['key'] as String? ?? '').isNotEmpty)
          selectNewSource('Другой API');
        endpoint.text = prefs['customBase'] ?? '';
        customName.text = prefs['customName'] ?? '';
        secret.clear();
        status = path == 'cache/clear'
            ? tr('Кэш очищен.')
            : payload.isEmpty
                ? ''
                : tr('Настройки сохранены.');
      });

  Future<bool> confirm(String prompt) async =>
      (await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(title: Text(prompt), actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(tr('Отмена'))),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(tr('Подтвердить'))),
              ]))) ??
      false;

  Future<void> closeFile() async {
    if (!await confirm(tr('Закрыть таблицу и убрать результаты из окна?')))
      return;
    if (file.isNotEmpty) await api('document/close', {'document': file});
    setState(() {
      name = '';
      promptDrafts.clear();
      file = '';
      googleDocument = '';
      savedSheet = '';
      rows = [];
      pictures = [];
      largeRowCount = null;
      diskMode = false;
      headers = [];
      source = 0;
      contextCol = -1;
      page = 0;
      resetRanges();
      reset();
    });
  }

  void navigate(WorkspacePage next) {
    if (working || pageView == next) return;
    setState(() {
      pageView = next;
      if (!running) status = '';
      secret.clear();
      clearKeyDrafts();
    });
    if (next == WorkspacePage.settings && !running)
      settingsRequest('settings', {});
  }

  String catalogSummary(Map<String, dynamic> reply) =>
      reply.containsKey('languages')
          ? '${tr("Доступно языков")}: ${(reply["languages"] as List).length}'
          : '${tr("доступно моделей")}: ${(reply["models"] as List).length}';

  Widget enginePanel() => group(tr('Движок перевода'), [
        pick(
          tr('Провайдер'),
          namedEngine ? 'local:${model.text}' : provider,
          providerNames,
          (v) {
            separateLocal = v.startsWith('local:');
            if (separateLocal) {
              provider = 'Ollama';
              model.text = v.substring(6);
              return;
            }
            provider = v;
            if (v != demo && v != 'Ollama' && !v.startsWith('source:')) {
              keyProvider = v;
              secret.clear();
            }
            model.text = defaults[v] ?? '';
          },
        ),
        if (provider == 'Другой API' || provider.startsWith('source:'))
          IconButton(
              tooltip: tr('Название подключения'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: busy ? null : renameProvider),
        if (!namedEngine && provider != demo && !isMachine(provider))
          SizedBox(
            width: 220,
            child: TextField(
              controller: model,
              enabled: !busy,
              onChanged: (_) => setState(reset),
              decoration: InputDecoration(
                labelText: tr('Имя модели'),
                border: OutlineInputBorder(),
              ),
            ),
          ),
        if (provider == demo)
          Text(tr('Готовый перевод реплик примера · без ключа')),
        if (!namedEngine && provider != demo && !isMachine(provider))
          OutlinedButton(
            onPressed: busy ? null : models,
            child: Text(provider == 'Ollama'
                ? tr('Установленные модели')
                : tr('Получить список моделей')),
          ),
        if (provider == 'Ollama' && !namedEngine) ...[
          OutlinedButton(
            onPressed: busy
                ? null
                : () => perform(() async {
                      setState(
                        () => status = tr('Ollama скачивает модель…'),
                      );
                      await api('pull', {'model': model.text});
                      status = tr('Модель скачана.');
                    }),
            child: Text(tr('Скачать модель')),
          ),
        ],
        if (isMachine(provider)) Text(tr('Машинный перевод текста')),
        if (provider != demo && provider != 'Ollama' && !isMachine(provider))
          Text(
            tr('Текст и выбранный контекст будут отправлены провайдеру.'),
          ),
      ]);

  bool get renameOnly =>
      keyProvider == 'Другой API' &&
      secret.text.trim().isEmpty &&
      endpoint.text.trim() == prefs['customBase'] &&
      endpoint.text.trim().isNotEmpty &&
      customName.text.trim() != (prefs['customName'] ?? '');

  Widget apiPage() => ListView(
          key: const PageStorageKey('api-page'),
          padding: const EdgeInsets.all(20),
          children: [
            enginePanel(),
            if (provider != demo)
              ApiStatus(provider, providerNames[provider] ?? provider,
                  key: ValueKey(provider)),
            group(tr('Ключи API'), [
              SizedBox(width: double.infinity, child: namedKeys()),
              DropdownButton<String>(
                  value: keyProvider,
                  items: [
                    for (final p in [
                      'OpenAI',
                      'DeepSeek',
                      googleTranslate,
                      'Другой API'
                    ])
                      DropdownMenuItem(value: p, child: Text(tr(p)))
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                            keyProvider = v!;
                            secret.clear();
                            status = '';
                          })),
              if (keyProvider == 'Другой API')
                SizedBox(
                    width: 230,
                    child: TextField(
                        controller: customName,
                        onChanged: (_) => setState(() {}),
                        enabled: !busy,
                        decoration: InputDecoration(
                            labelText: tr('Название подключения'),
                            hintText: customLabel,
                            border: const OutlineInputBorder()))),
              if (keyProvider == 'Другой API')
                SizedBox(
                    width: 340,
                    child: TextField(
                        controller: endpoint,
                        onChanged: (_) => setState(() {}),
                        enabled: !busy,
                        decoration: InputDecoration(
                            labelText: tr('Базовый URL провайдера'),
                            hintText: 'https://…/v1',
                            border: OutlineInputBorder()))),
              SizedBox(
                  width: 300,
                  child: TextField(
                      controller: secret,
                      enabled: !busy,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                          labelText: tr('Новый API-ключ'),
                          border: OutlineInputBorder()))),
              FilledButton(
                  onPressed: busy || (secret.text.trim().isEmpty && !renameOnly)
                      ? null
                      : () async {
                          if (renameOnly) {
                            await perform(() async {
                              final reply = await api('provider/name', {
                                'provider': keyProvider,
                                'name': customName.text
                              });
                              prefs['customName'] = reply['name'];
                              customName.text = reply['name'];
                              status = tr('Настройки сохранены.');
                            });
                            return;
                          }
                          await settingsRequest('settings', {
                            'provider': keyProvider,
                            'key': secret.text,
                            if (keyProvider == 'Другой API')
                              'customName': customName.text,
                            if (keyProvider == 'Другой API')
                              'customBase': endpoint.text
                          });
                        },
                  child: Text(tr(
                      renameOnly ? 'Сохранить изменения' : 'Сохранить ключ'))),
              OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => perform(() async {
                            final response =
                                await api('models', {'provider': keyProvider});
                            status = catalogSummary(response);
                          }),
                  child: Text(tr('Проверить сохранённое подключение'))),
              if (prefs['keys']?[keyProvider] == true)
                TextButton(
                    onPressed: busy
                        ? null
                        : () async {
                            if (await confirm(
                                '${tr('Удалить сохранённый ключ')} $keyProvider?'))
                              await settingsRequest('settings',
                                  {'provider': keyProvider, 'key': ''});
                          },
                    child: Text(tr('Удалить сохранённый ключ'))),
              Text(prefs['linuxStorage'] == true
                  ? tr(
                      'Ключ хранится в личной папке Linux с доступом только для владельца.')
                  : tr(
                      'Ключ хранится на этом компьютере под защитой вашей учётной записи Windows.')),
            ]),
            Card(child: SwitchListTile(
              title: Text(tr('Требовать HTTPS для удалённых API')),
              subtitle: Text(tr(prefs['requireHttps'] == false
                  ? 'HTTP разрешён. При подключении по HTTP ключ и текст передаются без шифрования.'
                  : 'Локальные модели могут использовать HTTP на этом компьютере.')),
              value: prefs['requireHttps'] != false,
              onChanged: busy || !prefs.containsKey('requireHttps') ? null : (require) async {
                if (!require && !await confirm(tr('Разрешить HTTP для всех пользовательских API? При подключении по HTTP ключ и текст передаются без шифрования.'))) return;
                await perform(() async {
                  prefs = await api('settings', {'requireHttps': require});
                  status = tr('Настройки сохранены.');
                });
              })),
            if (provider != keyProvider)
              ApiStatus(
                  keyProvider, providerNames[keyProvider] ?? tr(keyProvider),
                  key: ValueKey('key-$keyProvider')),
            if (status.isNotEmpty) SelectableText(status),
          ]);

  Widget appearancePage() =>
      ListView(padding: const EdgeInsets.all(20), children: [
        group(tr('Фон приложения'), [
          for (final option in const {'plain': 'Классический', 'pond': 'Фон с рыбами из букв', 'sakura': 'Сакура'}.entries)
            ChoiceChip(
              label: Text(tr(option.value)),
              selected: background == option.key,
              onSelected: busy || prefs.isEmpty ? null : (selected) {
                if (selected) changeAppearance({'background': option.key});
              },
            ),
          if (animatedBackground)
            SwitchListTile(
                title: Text(tr('Анимация фона')),
                value: prefs['pondMotion'] != false,
                onChanged: busy
                    ? null
                    : (v) => changeAppearance({'pondMotion': v})),
        ]),
        if (status.isNotEmpty) SelectableText(status),
      ]);

  bool separateLocal = false;
  bool get namedEngine => separateLocal && provider == 'Ollama' &&
      (prefs['localEngines'] ?? []).contains(model.text);

  Map<String, dynamic> localCatalog = {};
  String gib(num bytes) => '${(bytes / 1073741824).toStringAsFixed(1)} ${tr("ГиБ")}';

  Future<void> refreshLocal() async {
    localCatalog = await api('local/catalog', {});
    prefs = await api('settings', {});
  }

  void importLocal() {
    final input = html.FileUploadInputElement()..accept = '.gguf';
    input.onChange.first.then((_) {
      final f = input.files?.first;
      if (f == null) return;
      perform(() async {
        setState(() => status = tr('Импорт модели…'));
        final req = html.HttpRequest()..open('POST', '/api/local/import');
        req.setRequestHeader('Content-Type', 'application/octet-stream');
        req.setRequestHeader('X-Model-Name', Uri.encodeComponent(f.name.replaceFirst(RegExp(r'\.gguf$', caseSensitive:false), '')));
        final done = req.onLoadEnd.first;
        req.send(f);
        await done;
        if (req.status == 0) throw Exception(tr('Локальный сервер недоступен.'));
        final reply = jsonDecode(req.responseText!) as Map;
        if (req.status != 200) throw Exception(reply['error']);
        await refreshLocal();
        status = '${tr("Модель добавлена")} · ${reply["model"]}';
      });
    });
    input.click();
  }

  final catalogSearch = TextEditingController();
  List<dynamic> hubRows = [];
  String nextHubCursor = '', hubError = '';
  List<String> hubPages = [''];
  bool hubBusy = false, ggufOnly = false;
  bool hardwarePriority = true;
  int hubRequest = 0;
  Timer? hubTimer;

  Future<void> fetchHub(List<String> pages) async {
    final generation = ++hubRequest;
    setState(() { hubBusy = true; hubError = ''; });
    try {
      final reply = await api('hub/models', {'search': catalogSearch.text.trim(),
        'gguf': ggufOnly, 'cursor': pages.last});
      if (!mounted || generation != hubRequest) return;
      setState(() {
        hubRows = reply['models']; nextHubCursor = reply['cursor']; hubPages = pages;
      });
    } catch (error) {
      if (mounted && generation == hubRequest) setState(() => hubError = error.toString());
    } finally {
      if (mounted && generation == hubRequest) setState(() => hubBusy = false);
    }
  }

  void resetHub({bool debounce = false}) {
    hubTimer?.cancel();
    ++hubRequest;
    setState(() {
      hubRows = []; hubPages = ['']; nextHubCursor = ''; hubBusy = true; hubError = '';
    });
    if (debounce) {
      hubTimer = Timer(const Duration(milliseconds: 450), () => fetchHub(['']));
    } else {
      fetchHub(['']);
    }
  }
  String? downloadingModel;

  void selectLocal(String name) => setState(() {
    provider = 'Ollama';
    model.text = name;
    separateLocal = true;
    reset();
    pageView = WorkspacePage.translation;
  });

  Widget modelBrowser() {
    final installed = {
      for (final item in localCatalog['models'] ?? [])
        (item['name'] as String).toLowerCase(): item['name'] as String,
    };
    final pc = localCatalog['pc'];
    final ram = (pc?['available'] as num?) ?? 0;
    final vram = ((pc?['gpus'] as List?) ?? []).fold<num>(0,
        (largest, gpu) => gpu['free'] > largest ? gpu['free'] : largest);
    // Keep the Hub's popularity order within each memory tier.
    int tier(dynamic m) {
      if (m['gguf'] != true) return 4;
      final needed = m['required'] as num?;
      if (needed == null) return 2;
      if (vram >= needed) return 0;
      if (ram >= needed) return 1;
      return ram == 0 ? 2 : 3;
    }
    final ordered = hardwarePriority
        ? [for (var level = 0; level <= 4; level++) ...hubRows.where((m) => tier(m) == level)]
        : hubRows;
    const estimates = ['Помещается в видеопамять', 'Помещается в ОЗУ',
      'Недостаточно данных для оценки', 'Мало свободной памяти'];
    final online = localCatalog.containsKey('models') && localCatalog['error'] == null;
    return ListView(padding: const EdgeInsets.all(20), children: [
      group(tr('Каталог моделей'), [
        TextField(maxLength: 200, onChanged: (_) => resetHub(debounce: true),
          controller: catalogSearch,
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: tr('Поиск модели'))),
        FilterChip(label: Text(tr('Сначала для моего ПК')), selected: hardwarePriority,
          onSelected: (v) => setState(() => hardwarePriority = v)),
        if (hardwarePriority && pc != null)
          Text('RAM · ${gib(ram)}   VRAM · ${gib(vram)}'),
        FilterChip(label: const Text('GGUF · Ollama'), selected: ggufOnly,
          onSelected: (v) { ggufOnly = v; resetHub(); }),
        TextButton.icon(onPressed: busy ? null : () { resetHub(); perform(refreshLocal); },
          icon: const Icon(Icons.refresh), label: Text(tr('Обновить'))),
        if (hubBusy || working) const LinearProgressIndicator(),
        if (hubError.isNotEmpty) Text(hubError),
        if (localCatalog['error'] != null) Text(localCatalog['error']),
        if (status.isNotEmpty) SelectableText(status),
      ]),
      if (!hubBusy && hubError.isEmpty && hubRows.isEmpty) ListTile(title: Text(tr('Моделей не найдено'))),
      LayoutBuilder(builder: (context, bounds) {
        final columns = (bounds.maxWidth / 300).floor().clamp(1, 3);
        final width = (bounds.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final m in ordered) Builder(builder: (context) {
            final repo = m['repo'] as String;
            final tag = 'hf.co/$repo';
            final existing = installed.entries.where((e) =>
                e.key == tag.toLowerCase() || e.key.startsWith('${tag.toLowerCase()}:')).firstOrNull?.value;
            final color = m['gguf'] == true ? const Color(0xff255c51) : const Color(0xff483d85);
            final fetching = downloadingModel == tag;
            return SizedBox(width: width, child: Card(
              clipBehavior: Clip.antiAlias, margin: EdgeInsets.zero,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(height: 110, padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(gradient: LinearGradient(
                    colors: [color, Color.lerp(color, Colors.black, .42)!],
                    begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  child: Row(children: [
                    Icon(m['gguf'] == true ? Icons.memory : Icons.layers_outlined, size: 46, color: Colors.white),
                    const SizedBox(width: 14),
                    Expanded(child: Text(repo.split('/').last, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white))),
                  ])),
                Padding(padding: const EdgeInsets.all(16), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Hugging Face · ${repo.split("/").first}'),
                    const SizedBox(height: 4),
                    Text([if (m['gguf'] == true) 'GGUF', if (m['task'] != '') m['task'], '↓ ${m["downloads"]}'].join(' · ')),
                    if (hardwarePriority && m['gguf'] == true)
                      Text([tr(estimates[tier(m)]), if (m['required'] != null)
                        '≈ ${gib(m["required"])}'].join(' · ')),
                    TextButton(onPressed: () => html.window.open('https://huggingface.co/$repo' , '_blank', 'noopener,noreferrer'), child: const Text('Hugging Face ↗')),
                    const SizedBox(height: 14),
                    if (fetching) const LinearProgressIndicator(),
                    if (existing != null)
                      OutlinedButton.icon(onPressed: busy ? null : () => selectLocal(existing),
                        icon: const Icon(Icons.check_circle_outline), label: Text(tr('Выбрать модель')))
                    else if (m['gguf'] == true)
                      FilledButton.icon(icon: const Icon(Icons.download),
                        label: Text(tr(fetching ? 'Ollama скачивает модель…' : 'Скачать модель')),
                        onPressed: busy || !online ? null : () => perform(() async {
                          setState(() => downloadingModel = tag);
                          try {
                            await api('hub/install', {'repo': repo, 'ticket': m['ticket']});
                            await refreshLocal();
                            status = localCatalog['error'] ?? tr('Модель скачана.');
                          } finally {
                            downloadingModel = null;
                          }
                        })),
                  ])),
              ])));
          }),
        ]);
      }),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(icon: const Icon(Icons.chevron_left), onPressed: hubBusy || hubPages.length < 2
          ? null : () => fetchHub(hubPages.sublist(0, hubPages.length - 1))),
        Text('${hubPages.length}'),
        IconButton(icon: const Icon(Icons.chevron_right), onPressed: hubBusy || nextHubCursor.isEmpty
          ? null : () => fetchHub([...hubPages, nextHubCursor])),
      ]),
    ]);
  }

  Widget localPage() {
    final pc = localCatalog['pc'];
    final guard = prefs['localGuard'] != false;
    return ListView(padding: const EdgeInsets.all(20), children: [
      group(tr('Локальные модели'), [
        Text(tr('Запустите Ollama и выберите однофайловую модель GGUF. Установленные модели появятся в списке движков.')),
        OutlinedButton.icon(onPressed: busy ? null : importLocal, icon: const Icon(Icons.file_open), label: Text(tr('Добавить GGUF'))),
        TextButton(onPressed: busy ? null : () => perform(refreshLocal), child: Text(tr('Обновить'))),
        if (localCatalog['error'] != null) Text(localCatalog['error']),
        if (working) const LinearProgressIndicator(),
        if (status.isNotEmpty) SelectableText(status),
      ]),
      group(tr('Конфигурация ПК'), [
        if (pc != null) Text([
          '${pc["cpu"]} · ${pc["threads"]} CPU',
          'RAM · ${gib(pc["available"])} / ${gib(pc["ram"])}',
          for (final gpu in pc['gpus']) '${gpu["name"]} · VRAM ${gib(gpu["free"])} / ${gib(gpu["total"])}',
        ].join('\n')),
        SwitchListTile(value: guard, title: Text(tr('Проверять память перед запуском')),
          subtitle: Text(tr('Оценка учитывает размер модели и запас памяти. Если памяти мало, запуск блокируется.')),
          onChanged: busy ? null : (v) => settingsRequest('settings', {'localGuard':v})),
      ]),
      for (final m in localCatalog['models'] ?? [])
        Card(child: ListTile(title: Text(m['name']), subtitle: Text(
          '${tr("Размер модели")} · ${gib(m["size"])}   ${tr("Оценка памяти")} · ${gib(m["required"])}   ${tr(m["fits"] ? "Памяти достаточно" : "Мало свободной памяти")}'),
          trailing: IconButton(icon: const Icon(Icons.check_circle_outline), tooltip: tr('Выбрать модель'),
            onPressed: busy ? null : () => selectLocal(m['name'])))),
    ]);
  }

  Widget preferences() => ListView(
          key: const PageStorageKey('settings-page'),
          padding: const EdgeInsets.all(20),
          children: [
            Card(child: ListTile(leading: const Icon(Icons.memory), title: Text(tr('Локальные модели')),
                trailing: const Icon(Icons.chevron_right), onTap: busy ? null : () {
                  navigate(WorkspacePage.localModels);
                  perform(refreshLocal);
                })),
            Card(
                child: ListTile(
              leading: const Icon(Icons.hub_outlined),
              title: Text(tr('Статус API')),
              trailing: const Icon(Icons.chevron_right),
              onTap: working ? null : () => navigate(WorkspacePage.api),
            )),
            Card(
                child: ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: Text(tr('Логи API')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap:
                        working ? null : () => navigate(WorkspacePage.logs))),
            Card(
                child: ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: Text(tr('Оформление')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: working
                        ? null
                        : () => navigate(WorkspacePage.appearance))),
            group(tr('Память переводов'), [
              SwitchListTile(
                  title: Text(tr('Повторно использовать переводы')),
                  subtitle: Text(tr(
                      'Учитываются исходный текст, контекст, языки, провайдер и модель.')),
                  value: prefs['cache'] == true,
                  onChanged: busy || prefs.isEmpty
                      ? null
                      : (v) => settingsRequest('settings', {'cache': v})),
              Text('${tr('Сохранено переводов')}: ${prefs['count'] ?? '…'}'),
              OutlinedButton(
                  onPressed: busy || prefs.isEmpty
                      ? null
                      : () async {
                          if (await confirm(
                              tr('Очистить память переводов для всех таблиц?')))
                            await settingsRequest('cache/clear', {});
                        },
                  child: Text(tr('Очистить кэш'))),
            ]),
            if (status.isNotEmpty) SelectableText(status),
          ]);

  Future<void> chooseInterfaceLanguage() async {
    final selected = await showDialog<String>(
        context: context,
        builder: (ctx) =>
            SimpleDialog(title: Text(tr('Язык интерфейса')), children: [
              for (final lang in interfaceLanguages.entries)
                SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, lang.key),
                    child: Row(children: [
                      Expanded(child: Text(lang.value)),
                      if (lang.key == interfaceLanguage) const Icon(Icons.check)
                    ]))
            ]));
    if (selected == null || selected == interfaceLanguage) return;
    await perform(() async {
      await api('settings', {'language': selected});
      interfaceLanguage = selected;
      status = '';
    });
  }

  String name = '', file = '';
  List<String> headers = [], results = [];
  List<List<String>> rows = [];
  int source = 0, contextCol = -1, page = 0;
  final agents = <AgentRange>[AgentRange(1, 0)];
  final completed = <int>{};
  final reserved = <int>{};

  bool diskMode = false;
  int resultEpoch = 0;
  List<dynamic> pictures = [];
  int? largeRowCount;
  int get rowCount => largeRowCount ?? rows.length;
  String get previewNotice => tr('Для большой таблицы предпросмотр отключён. Выберите диапазон строк для перевода. Готовый результат можно скачать.');

  void resetRanges() {
    for (final agent in agents) {
      agent.dispose();
    }
    agents.clear();
    agents.add(AgentRange(1, rowCount));
    reserved.clear();
  }

  (int, int)? rangeBounds(AgentRange agent) {
    final first = int.tryParse(agent.first.text.trim());
    final last = int.tryParse(agent.last.text.trim());
    if (first == null ||
        last == null ||
        first < 1 ||
        last > rowCount ||
        first > last) return null;
    return (first - 1, last);
  }

  Widget rangeField(
          TextEditingController controller, String label, bool enabled) =>
      SizedBox(
        width: 120,
        child: TextField(
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
                labelText: tr(label), border: const OutlineInputBorder())),
      );
  String provider = demo, from = '中文', to = 'Русский', status = '';

  @override
  void initState() {
    super.initState();
    html.window.addEventListener('pagehide', pageHidden);
    openExample().then((_) {
      if (mounted) checkUpdates(notify: true);
    });
  }

  Map<String, dynamic> news = {};
  bool checkingNews = false;
  String newsError = '';

  Future<void> checkUpdates({bool notify = false}) async {
    if (checkingNews) return;
    setState(() {
      checkingNews = true;
      newsError = '';
    });
    try {
      final local = await api('updates/news', {});
      if (!mounted) return;
      setState(() => news = local);
      final reply =
          local['source'] == '' ? local : await api('updates/check', {});
      if (!mounted) return;
      setState(() {
        news = reply;
        newsError = reply['error'] ?? '';
      });
      final latest = reply['releases'].first;
      if (notify &&
          reply['unread'] == true &&
          !busy &&
          ModalRoute.of(context)?.isCurrent == true) {
        final open = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                  title: Text(
                      '${tr(latest["version"] == reply["installed"] ? "Что нового" : "Доступно обновление")} · ${latest["version"]}'),
                  content: SingleChildScrollView(
                      child: Text((latest['notes'] as List)
                          .map((n) => '• $n')
                          .join('\n\n'))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(tr('Закрыть'))),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(tr('Обновления'))),
                  ],
                ));
        if (!mounted) return;
        if (open == true) navigate(WorkspacePage.updates);
        await api('updates/seen', {'version': latest['version']});
      }
    } catch (e) {
      newsError = e.toString();
    } finally {
      if (mounted) setState(() => checkingNews = false);
    }
  }

  Future<void> editFeed() async {
    var url = news['source'] as String? ?? '';
    final chosen = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: Text(tr('Источник обновлений')),
                content: TextFormField(
                    initialValue: url,
                    onChanged: (v) => url = v,
                    decoration: const InputDecoration(
                        labelText: 'HTTPS URL',
                        hintText: 'https://…/release-news.json')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(tr('Отмена'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, url.trim()),
                      child: Text(tr('Сохранить изменения')))
                ]));
    if (chosen == null || !mounted) return;
    try {
      setState(() => checkingNews = true);
      news = await api('updates/source', {'url': chosen});
    } catch (e) {
      if (mounted) setState(() => newsError = e.toString());
      return;
    } finally {
      if (mounted) setState(() => checkingNews = false);
    }
    if (mounted) await checkUpdates();
  }

  Widget updatesPage() =>
      ListView(padding: const EdgeInsets.all(20), children: [
        group(tr('Обновления'), [
          Text('${tr("Установленная версия")} · ${news["installed"] ?? "…"}'),
          OutlinedButton.icon(
              onPressed: checkingNews ? null : () => checkUpdates(),
              icon: const Icon(Icons.refresh),
              label: Text(tr('Проверить обновления'))),
          TextButton(
              onPressed: checkingNews ? null : editFeed,
              child: Text(tr('Источник обновлений'))),
          if (!checkingNews &&
              newsError.isEmpty &&
              (news['source'] ?? '') != '')
            Text(news['installed'] == news['releases'].first['version']
                ? tr('Установлена актуальная версия.')
                : '${tr("Доступно обновление")} · ${news["releases"].first["version"]}'),
          if (news['source'] == '')
            Text(tr(
                'Показаны новости этой сборки. Для проверки новых версий добавьте адрес источника.')),
        ]),
        if (checkingNews) const LinearProgressIndicator(),
        if (newsError.isNotEmpty) Text(newsError),
        for (final item in news['releases'] ?? [])
          group('${item["version"]} · ${item["date"]}', [
            for (final note in item['notes'])
              SizedBox(width: double.infinity, child: Text('• $note')),
            if (news['available'] == true && item == news['releases'].first && (item['url'] ?? '').isEmpty)
              Text(tr('Новости опубликованы. Ссылка на скачивание появится здесь.')),
            if ((item['url'] ?? '').isNotEmpty)
              OutlinedButton.icon(
                  onPressed: () => html.window.open(item['url'], '_blank'),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(tr(news['available'] == true && item == news['releases'].first ? 'Обновить' : 'Открыть страницу выпуска'))),
          ]),
      ]);

  Future<void> openExample() => perform(() async {
        prefs = await api('settings', {});
        endpoint.text = prefs['customBase'] ?? '';
        customName.text = prefs['customName'] ?? '';
        setState(() {});
        final example = await api('example/open', {});
        interfaceLanguage = example['language'] ?? 'ru';
        applyTable(example['name'], example['document'], example);
        provider = demo;
        model.clear();
        from = '中文';
        to = 'Русский';
        sources = (await api('sources', {}))['sources'];
      });
  final model = TextEditingController();
  bool working = false;
  bool get running => agents.any((agent) => agent.running);
  bool get busy => working || running;
  final langs = [
    'English',
    'Русский',
    'Deutsch',
    'Français',
    'Español',
    '中文',
    '日本語',
  ];

  @override
  void dispose() {
    html.window.removeEventListener('pagehide', pageHidden);
    releaseDocument(file);
    for (final agent in agents) {
      agent.dispose();
    }
    secret.dispose();
    for (final draft in keyDrafts) {
      draft.dispose();
    }
    endpoint.dispose();
    customName.dispose();
    model.dispose();
    hubTimer?.cancel();
    catalogSearch.dispose();
    super.dispose();
  }

  void reset() {
    resultEpoch++;
    mirrorCells.clear();
    headerTask = null;
    completed.clear();
    for (final agent in agents) {
      agent.message = '';
    }
    results = List.filled(rowCount, '');
    status = '';
  }

  Future<void> perform(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      working = true;
      status = '';
    });
    try {
      await action();
    } catch (e) {
      status = e.toString().replaceFirst('Exception: ', '');
    } finally {
      setState(() {
        working = false;
      });
    }
  }

  void releaseDocument(String document) {
    if (document.isEmpty) return;
    html.window.navigator.sendBeacon(
        '/api/document/close',
        html.Blob([
          jsonEncode({'document': document})
        ], 'application/json'));
  }

  void pageHidden(html.Event event) {
    if (event is html.PageTransitionEvent && event.persisted == true) return;
    releaseDocument(file);
  }

  void applyTable(String filename, String document, Map<String, dynamic> data) {
    releaseDocument(file);
    setState(() {
      googleDocument = '';
      savedSheet = '';
      name = filename;
      file = document;
      diskMode = data['diskMode'] == true;
      pictures = data['pictures'] ?? [];
      largeRowCount = data['previewDisabled'] == true ? data['rowCount'] as int : null;
      headers = List<String>.from(data['headers']);
      textColumns = [
        for (final cols in data['textColumns']) List<int>.from(cols)
      ];
      rows = [for (final row in data['rows']) List<String>.from(row)];
      source = headers.contains('text') ? headers.indexOf('text') : 0;
      contextCol = headers.indexOf('context');
      if (source == contextCol) contextCol = -1;
      resetRanges();
      page = 0;
      reset();
    });
  }

  String googleSession = '',
      googleDocument = '',
      googleLink = '',
      savedSheet = '';
  int googleSheetId = 0;

  Future<void> openGoogle() => perform(() async {
        var link = googleLink;
        var credentials = '';
        final accepted = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                    title: const Text('Google Sheets'),
                    content: SizedBox(
                        width: 480,
                        child: SingleChildScrollView(
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                              TextFormField(
                                  initialValue: link,
                                  onChanged: (v) => link = v,
                                  decoration: InputDecoration(
                                      labelText: tr('Ссылка на таблицу'))),
                              if (googleSession.isEmpty) ...[
                                Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    child: Text(tr(
                                        'Включите Google Sheets API в Google Cloud. Вставьте содержимое JSON клиента OAuth типа Desktop app и войдите в браузере.'))),
                                TextField(
                                    obscureText: true,
                                    enableSuggestions: false,
                                    autocorrect: false,
                                    onChanged: (v) => credentials = v,
                                    decoration: const InputDecoration(
                                        labelText: 'OAuth JSON')),
                              ],
                            ]))),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(tr('Отмена'))),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(tr('Далее')))
                    ]));
        if (accepted != true || !mounted) return;
        link = link.trim();
        final uri = Uri.tryParse(link);
        if (uri?.scheme != 'https' ||
            uri?.host != 'docs.google.com' ||
            !uri!.path.startsWith('/spreadsheets/d/'))
          throw Exception(tr('Ссылка на таблицу') +
              ' · https://docs.google.com/spreadsheets/d/…');
        if (googleSession.isEmpty) {
          dynamic config;
          try {
            config = jsonDecode(credentials);
          } catch (_) {
            throw Exception(tr('Проверьте JSON клиента OAuth.'));
          }
          if (config is! Map || config['installed'] is! Map)
            throw Exception(tr('Проверьте JSON клиента OAuth.'));
          setState(() => status = tr('Завершите вход в браузере.'));
          googleSession =
              (await api('sheets/auth', {'config': config}))['session'];
        }
        final reply =
            await api('sheets/list', {'session': googleSession, 'link': link});
        if (!mounted) return;
        final sheets = reply['sheets'] as List;
        if (sheets.isEmpty) throw Exception(tr('Нет доступных листов.'));
        final selected = await showDialog<int>(
            context: context,
            builder: (ctx) =>
                SimpleDialog(title: Text(tr('Выберите лист')), children: [
                  for (final sh in sheets)
                    SimpleDialogOption(
                        onPressed: () => Navigator.pop(ctx, sh['sheetId']),
                        child: Text(sh['title']))
                ]));
        if (selected == null) {
          status = '';
          return;
        }
        final data = await api('sheets/open',
            {'session': googleSession, 'link': link, 'sheetId': selected});
        applyTable(data['name'], '', data);
        googleDocument = data['document'];
        googleSheetId = selected;
        googleLink = link;
        status = '';
      });

  Future<void> saveGoogle() => perform(() async {
        if (!await confirm(
            tr('Создать переведённый лист в этой Google-таблице?'))) return;
        final data = await api('sheets/save', {
          'session': googleSession,
          'document': googleDocument,
          'link': googleLink,
          'sheetId': googleSheetId,
          'to': to,
          'mirror': mirror,
          'changes': mirror
              ? [
                  for (final e in mirrorCells.entries)
                    [e.key.$1, e.key.$2, e.value]
                ]
              : [
                  [0, headers.length, '${tr("Перевод")} ($to)'],
                  for (final r in completed) [r + 1, headers.length, results[r]]
                ],
        });
        savedSheet = data['link'];
        status = '${tr("Лист сохранён")} · ${data["title"]}';
      });

  void chooseFile() {
    final input = html.FileUploadInputElement()..accept = '.csv,.xlsx';
    input.onChange.first.then((_) {
      final f = input.files?.first;
      if (f == null) return;
      perform(() async {
        if (f.size > 10000000000)
          throw Exception(tr('Предел размера файла — 10 ГБ.'));
        final suffix = f.name.split('.').last.toLowerCase();
        if (suffix != 'csv' && suffix != 'xlsx')
          throw Exception(tr('Открыть CSV / XLSX'));
        final req = html.HttpRequest()..open('POST', '/api/upload/$suffix');
        req.setRequestHeader('Content-Type', 'application/octet-stream');
        final done = req.onLoadEnd.first;
        req.send(f);
        await done;
        if (req.status == 0) throw Exception('Локальный сервер недоступен.');
        final data = jsonDecode(req.responseText!) as Map<String, dynamic>;
        if (req.status != 200)
          throw Exception(data['error'] ?? 'Ошибка загрузки');
        final document = data['document'] as String;
        try {
          if (data['parts'] != null) {
            final rows = <dynamic>[];
            for (var i = 0; i < data['parts']; i++) {
              final part = await api('document/part', {'document': document, 'number': i});
              rows.addAll(part['rows']);
            }
            data['rows'] = rows;
          }
          applyTable(f.name, document, data);
          if (largeRowCount != null && mounted) {
            await showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(tr('Предпросмотр отключён')),
                content: Text('${f.name} · $rowCount × ${headers.length}\n\n$previewNotice'),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Закрыть')))],
              ),
            );
          }
        } catch (_) {
          releaseDocument(document);
          rethrow;
        }
      });
    });
    input.click();
  }

  Iterable<int> selectedRows(AgentRange agent) sync* {
    final bounds = rangeBounds(agent);
    if (bounds == null) return;
    for (var i = bounds.$1; i < bounds.$2; i++) { yield i; }
  }

  Iterable<int> available(AgentRange agent) => selectedRows(agent)
      .where((i) => !completed.contains(i) && !reserved.contains(i));

  (int, int)? suggestRange() {
    return firstFreeRange(rowCount, agents.map(rangeBounds).nonNulls, completed, reserved);
  }

  void startAgent(AgentRange agent) {
    if (working || agent.running) return;
    if (from == to) {
      setState(() => status = tr('Выберите разные языки.'));
      return;
    }
    final pending = available(agent).toList();
    if (pending.isEmpty) return;
    setState(() {
      status = '';
      agent.message = '';
      reserved.addAll(pending);
      agent.pending.addAll(pending);
    });
    dispatch();
  }

  void cancelPending(AgentRange agent) {
    reserved.removeAll(agent.pending);
    agent.pending.clear();
  }

  void dispatch() {
    final limit = provider == 'Ollama' ? 1 : 2;
    var occupied = agents.fold<int>(0, (sum, a) => sum + a.active.length);
    while (occupied < limit) {
      AgentRange? chosen;
      for (final agent in agents) {
        if (agent.pending.isNotEmpty &&
            (chosen == null || agent.active.length < chosen.active.length))
          chosen = agent;
      }
      if (chosen == null) return;
      final index = chosen.pending.first;
      chosen.pending.remove(index);
      chosen.active.add(index);
      occupied++;
      unawaited(translateRow(chosen, index));
    }
  }

  Future<String> translateText(String text, String context) async {
    final data = await api('translate', {
      'provider': provider,
      'model': model.text,
      'prompt': prompt,
      'from': from,
      'to': to,
      'text': text,
      'context': context,
    });
    return data['text'] as String;
  }

  Future<void> storeEdit(int row, int column, String translation) async {
    await api('document/edit', {'document': file, 'epoch': resultEpoch,
      'r': row, 'c': column, 'text': translation});
  }

  Iterable<dynamic> pagePictures(int end) => pictures.where((item) {
    final row = item['row'] as int?;
    if (row == null || row == 0) return page == 0;
    if (row > rowCount) return end == rowCount;
    return row > page && row <= end;
  });

  Widget pictureTile(dynamic item) {
    final url = item['url'] as String;
    final cell = item['cell'] as String;
    final label = [tr('Изображение'), if (cell.isNotEmpty) cell].join(' · ');
    Widget unavailable(BuildContext context, Object error, StackTrace? stack) =>
        Tooltip(message: tr('Изображение недоступно'), child: const Icon(Icons.broken_image_outlined));
    return Tooltip(message: label, child: OutlinedButton(
      onPressed: () => showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        title: Text(label),
        content: SizedBox(width: 800, height: 500, child: InteractiveViewer(
          maxScale: 5, child: Image.network(url, fit: BoxFit.contain, errorBuilder: unavailable))),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Закрыть')))],
      )),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Image.network(url, width: 80, height: 56, fit: BoxFit.contain,
          cacheWidth: 240, semanticLabel: label, errorBuilder: unavailable),
        if (cell.isNotEmpty) Text(cell),
      ]),
    ));
  }

  Future<void> translateCells(int r, List<String> values, List<int> columns) async {
    for (final c in columns) {
      final cell = (r, c);
      if (mirrorCells.containsKey(cell)) continue;
      final translation = await translateText(values[c], '');
      if (diskMode) await storeEdit(r, c, translation);
      mirrorCells[cell] = diskMode ? '' : translation;
    }
  }

  Future<void> translateRow(AgentRange agent, int index) async {
    try {
      final stored = largeRowCount == null ? null : await api('document/row', {'document': file, 'index': index});
      final row = stored == null ? rows[index] : List<String>.from(stored['values']);
      if (mirror) {
        await (headerTask ??=
            translateCells(0, headers, textColumns[0]).whenComplete(() => headerTask = null));
        await translateCells(index + 1, row, stored == null ? textColumns[index + 1] : List<int>.from(stored['columns']));
      } else {
        final translation = await translateText(
            row[source], contextCol < 0 ? '' : row[contextCol]);
        if (diskMode) {
          await storeEdit(index + 1, -1, translation);
        } else {
          results[index] = translation;
        }
      }
      completed.add(index);
    } catch (e) {
      cancelPending(agent);
      agent.message =
          '${tr("Строка")} ${index + 1}: ${e.toString().replaceFirst("Exception: ", "")}';
    } finally {
      reserved.remove(index);
      agent.active.remove(index);
      if (!agent.running && agent.message.isEmpty)
        agent.message = tr('Перевод завершён.');
      if (mounted) {
        setState(() {});
        dispatch();
      }
    }
  }

  Widget agentControls(AgentRange agent, int number) {
    final remaining = agent.running ? 0 : (agent.first.text == '1' && agent.last.text == '$rowCount')
        ? rowCount - completed.length - reserved.difference(completed).length
        : available(agent).length;
    final editable = !working && !agent.running;
    return Padding(
        key: ObjectKey(agent),
        padding: const EdgeInsets.all(8),
        child: Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('${tr("Агент")} $number'),
              rangeField(agent.first, 'Со строки', editable),
              rangeField(agent.last, 'По строку', editable),
              if (rangeBounds(agent) == null)
                Text('${tr("Допустимый диапазон")}: 1–${rowCount}'),
              if (!agent.running)
                FilledButton.icon(
                    onPressed: editable && remaining > 0
                        ? () => startAgent(agent)
                        : null,
                    icon: const Icon(Icons.play_arrow),
                    label: Text('${tr("Перевести")} ($remaining)')),
              if (agent.running) ...[
                Text(
                    '${tr("Осталось")}: ${agent.pending.length + agent.active.length}'),
                TextButton(
                    onPressed: agent.pending.isEmpty
                        ? null
                        : () => setState(() {
                              cancelPending(agent);
                              agent.message = tr(
                                  'Остановлено. Можно продолжить с этой строки.');
                            }),
                    child: Text(tr('Остановить'))),
              ],
              if (agent.message.isNotEmpty) Text(agent.message),
              if (agents.length > 1 && editable)
                IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: tr('Убрать агента'),
                    onPressed: () => setState(() {
                          agents.remove(agent);
                          agent.dispose();
                        })),
            ]));
  }

  Future<void> save() => perform(() async {
        if (diskMode) {
          final data = await api('document/download', {'document': file, 'epoch': resultEpoch,
            'mirror': mirror, 'header': 'Перевод ($to)'});
          html.AnchorElement(href: '/api/download/${data["download"]}')
            ..download = 'translated_$name'
            ..click();
          status = tr('Файл передан браузеру для скачивания.');
          return;
        }
        final req = html.HttpRequest()
          ..open('POST', '/api/document/export')
          ..responseType = 'arraybuffer';
        req.setRequestHeader('Content-Type', 'application/json');
        final done = req.onLoadEnd.first;
        req.send(jsonEncode({
          'document': file,
          if (!mirror) 'results': results,
          if (mirror)
            'mirror': [
              for (final e in mirrorCells.entries) [e.key.$1, e.key.$2, e.value]
            ],
          'to': to,
        }));
        await done;
        if (req.status == 0) throw Exception('Локальный сервер недоступен.');
        final bytes = (req.response as ByteBuffer).asUint8List();
        if (req.status != 200)
          throw Exception(jsonDecode(utf8.decode(bytes))['error']);
        final url = html.Url.createObjectUrlFromBlob(html.Blob([bytes]));
        html.AnchorElement(href: url)
          ..download = 'translated_$name'
          ..click();
        Timer(const Duration(seconds: 5), () => html.Url.revokeObjectUrl(url));
        status = tr('Файл передан браузеру для скачивания.');
      });

  Widget pick<T>(
    String label,
    T value,
    Map<T, String> choices,
    void Function(T) change,
  ) =>
      SizedBox(
        width: 196,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              isExpanded: true,
              isDense: true,
              value: value,
              items: [
                for (final e in choices.entries)
                  DropdownMenuItem(
                    value: e.key,
                    child: Text(e.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: busy
                  ? null
                  : (v) => setState(() {
                        change(v as T);
                        reset();
                      }),
            ),
          ),
        ),
      );
  String get background => prefs['background'] as String? ?? (prefs['pond'] == true ? 'pond' : 'plain');
  bool get sakura => background == 'sakura';
  bool get pond => background == 'pond';
  bool get animatedBackground => pond || sakura;

  Future<void> changeAppearance(Map<String, dynamic> options) => perform(() async {
    prefs = await api('settings', options);
  });

  static const languageCodes = {'English': 'EN', 'Русский': 'RU', 'Deutsch': 'DE',
    'Français': 'FR', 'Español': 'ES', '中文': 'ZH', '日本語': 'JA'};

  Widget group(String title, List<Widget> children) => Card(
        elevation: 0,
        margin: sakura ? const EdgeInsets.symmetric(vertical: 1) : null,
        color: sakura ? const Color(0xdaf4faf2) : pond ? const Color(0xf0ffffff) : Colors.white,
        shape: sakura ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xcdfdfffa))) : pond
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: Color(0xbfffffff)))
            : null,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: sakura ? const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xff153e37)) : Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: children,
              ),
            ],
          ),
        ),
      );

  Future<void> models() async {
    if (busy) return;
    Future<Map<String, dynamic>> fetch() {
      final request = api('models', {'provider': provider});
      request.ignore();
      return request;
    }

    var catalog = fetch();
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, update) => SimpleDialog(
                title: Text('${tr('Модели')} · ${providerNames[provider]}'),
                children: [
                  FutureBuilder<Map<String, dynamic>>(
                    future: catalog,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return ListTile(
                          leading: const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2)),
                          title: Text(tr('Загружаем список моделей…')),
                        );
                      }
                      if (snapshot.hasError) {
                        return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SelectableText(snapshot.error
                                      .toString()
                                      .replaceFirst('Exception: ', '')),
                                  TextButton.icon(
                                      icon: const Icon(Icons.refresh),
                                      label: Text(tr('Повторить')),
                                      onPressed: () =>
                                          update(() => catalog = fetch()))
                                ]));
                      }
                      final items =
                          List<String>.from(snapshot.requireData['models']);
                      if (items.isEmpty) {
                        return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(provider == 'Ollama'
                                ? tr('Установленных моделей пока нет.')
                                : tr(
                                    'Провайдер вернул пустой список. Проверьте доступ или укажите ID вручную.')));
                      }
                      return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final m in items)
                              SimpleDialogOption(
                                  onPressed: () => Navigator.pop(ctx, m),
                                  child: Text(m))
                          ]);
                    },
                  ),
                  SimpleDialogOption(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(tr('Отмена'))),
                ],
              )),
    );
    if (!mounted || selected == null || selected == model.text) return;
    setState(() {
      model.text = selected;
      reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cols = {
      for (int i = 0; i < headers.length; i++) i: '${i + 1}. ${headers[i]}',
    };
    final languages = {for (final l in langs) l: l};
    final end = (page + 10).clamp(0, rowCount).toInt();
    final visiblePictures = pagePictures(end).toList();
    final suggestion = pageView == WorkspacePage.translation ? suggestRange() : null;
    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(pageView == WorkspacePage.localModels ? tr('Локальные модели') : pageView == WorkspacePage.appearance
            ? tr('Оформление')
            : pageView == WorkspacePage.logs
                ? tr('Логи API')
                : pageView == WorkspacePage.api
                    ? tr('Статус API')
                    : 'Контекст'),
        leading: pageView == WorkspacePage.localModels || pageView == WorkspacePage.api ||
                pageView == WorkspacePage.logs ||
                pageView == WorkspacePage.appearance
            ? BackButton(
                onPressed:
                    working ? null : () => navigate(WorkspacePage.settings))
            : sakura ? Center(child: Container(width: 32, height: 32, alignment: Alignment.center,
                decoration: BoxDecoration(border: Border.all(color: const Color(0xff8eb2a3)), borderRadius: BorderRadius.circular(9)),
                child: const Text('文', style: TextStyle(fontFamily: 'serif', fontSize: 19, color: Color(0xffeffbf2))))) : Center(
                child: Image.network('fish-icon.png',
                    width: 34, height: 34, excludeFromSemantics: true)),
        actions: sakura ? [IconButton(
          tooltip: tr(prefs['pondMotion'] == false ? 'Включить анимацию' : 'Приостановить анимацию'),
          onPressed: busy ? null : () => changeAppearance({'pondMotion': prefs['pondMotion'] == false}),
          icon: Icon(prefs['pondMotion'] == false ? Icons.play_arrow : Icons.pause),
        )] : null,
        backgroundColor: sakura ? const Color(0xff153e37) : const Color(0xff153e36),
        foregroundColor: Colors.white,
      ),
      bottomNavigationBar: NavigationBar(
          selectedIndex: pageView == WorkspacePage.updates
              ? 4
              : pageView == WorkspacePage.catalog ? 2 : pageView == WorkspacePage.translation
                  ? 0
                  : 3,
          onDestinationSelected: working
              ? null
              : (i) {
                  if (i == 1) {
                    if (!busy) chooseInterfaceLanguage();
                    return;
                  }
                  if (i == 2) {
                    if (busy) return;
                    navigate(WorkspacePage.catalog);
                    resetHub();
                    perform(refreshLocal);
                    return;
                  }
                  if (i == 4) {
                    navigate(WorkspacePage.updates);
                    checkUpdates();
                    return;
                  }
                  navigate(i == 3
                      ? WorkspacePage.settings
                      : WorkspacePage.translation);
                },
          destinations: [
            NavigationDestination(
                icon: Icon(Icons.table_chart_outlined), label: tr('Перевод')),
            NavigationDestination(
                icon: const Icon(Icons.language),
                tooltip: interfaceLanguages[interfaceLanguage],
                label: tr('Язык интерфейса')),
            NavigationDestination(icon: const Icon(Icons.view_module_outlined), label: tr('Каталог моделей')),
            NavigationDestination(
                icon: Icon(Icons.settings_outlined), label: tr('Настройки')),
            NavigationDestination(
                icon: Badge(
                    isLabelVisible: news['available'] == true,
                    child: Icon(news['available'] == true
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_none)),
                tooltip: tr(news['available'] == true ? 'Доступно обновление' : 'Обновления'),
                label: tr('Обновления')),
          ]),
      body: Stack(fit: StackFit.expand, children: [
        if (animatedBackground)
          ExcludeSemantics(
              child: IgnorePointer(
                  child: HtmlElementView.fromTagName(
            key: ValueKey((background, prefs['pondMotion'] != false)),
            tagName: 'iframe',
            onElementCreated: (element) {
              final frame = element as html.IFrameElement;
              frame.tabIndex = -1;
              frame.setAttribute('aria-hidden', 'true');
              frame.style
                ..border = '0'
                ..width = '100%'
                ..height = '100%'
                ..pointerEvents = 'none';
              frame.src = '$background.html${prefs['pondMotion'] == false ? '#still' : ''}';
            },
          ))),
        pageView == WorkspacePage.updates
            ? updatesPage()
            : pageView == WorkspacePage.catalog ? modelBrowser()
            : pageView == WorkspacePage.localModels ? localPage()
            : pageView == WorkspacePage.appearance
                ? appearancePage()
                : pageView == WorkspacePage.logs
                    ? const ApiLogs()
                    : pageView == WorkspacePage.api
                        ? apiPage()
                        : pageView == WorkspacePage.settings
                            ? preferences()
                            : ListView(
                                padding: const EdgeInsets.all(20),
                                children: [
                                  Center(
                                    child: ConstrainedBox(
                                      constraints:
                                          BoxConstraints(maxWidth: sakura ? 960 : 1150),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (sakura)
                                            Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center,
                                              spacing: 20, children: [
                                                Text(tr('Перевод таблицы'), style: const TextStyle(fontFamily: 'Georgia', fontFamilyFallback: ['serif'], fontSize: 36, letterSpacing: -1, color: Color(0xff153e37))),
                                                Text('${languageCodes[from]}  →  ${languageCodes[to]}', style: const TextStyle(fontFamily: 'monospace', letterSpacing: 1.5, color: Color(0xff466358))),
                                              ])
                                          else Text(
                                            tr('Перевод таблицы'),
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineMedium,
                                          ),
                                          const SizedBox(height: 14),
                                          group(tr('Таблица'), [
                                            OutlinedButton.icon(
                                              onPressed:
                                                  busy ? null : chooseFile,
                                              icon:
                                                  const Icon(Icons.upload_file),
                                              label: Text(
                                                  tr('Открыть CSV / XLSX')),
                                            ),
                                            OutlinedButton.icon(
                                                onPressed:
                                                    busy ? null : openGoogle,
                                                icon: const Icon(
                                                    Icons.cloud_outlined),
                                                label: const Text(
                                                    'Google Sheets')),
                                            if (file.isNotEmpty ||
                                                googleDocument.isNotEmpty)
                                              Text(
                                                  '$name · ${rowCount} ${tr('строк')}'),
                                            if (file.isNotEmpty ||
                                                googleDocument.isNotEmpty)
                                              TextButton(
                                                  onPressed:
                                                      busy ? null : closeFile,
                                                  child: Text(tr(
                                                      'Закрыть и очистить файл'))),
                                            TextButton(
                                              onPressed:
                                                  busy ? null : openExample,
                                              child: Text(tr('Открыть пример')),
                                            ),
                                          ]),
                                          if (file.isNotEmpty ||
                                              googleDocument.isNotEmpty) ...[
                                            if (!isMachine(provider))
                                              group(
                                                  tr('Инструкции для перевода'),
                                                  [
                                                    SizedBox(
                                                        width: double.infinity,
                                                        child: TextFormField(
                                                          key: ValueKey(
                                                              promptModel),
                                                          initialValue: prompt,
                                                          enabled: !busy &&
                                                              provider != demo,
                                                          minLines: 2,
                                                          maxLines: 8,
                                                          decoration:
                                                              InputDecoration(
                                                            border:
                                                                const OutlineInputBorder(),
                                                            labelText: provider ==
                                                                    demo
                                                                ? tr(
                                                                    'Для промпта выберите ИИ в разделе «Движок перевода»')
                                                                : '${providerNames[provider]} · ${model.text}',
                                                            hintText: tr(
                                                                'Например, используйте «вы» и сохраняйте названия предметов на английском.'),
                                                            counterText:
                                                                '${tr('Символов')}: ${prompt.characters.length}',
                                                          ),
                                                          onChanged: (value) =>
                                                              setState(() {
                                                            promptDrafts[
                                                                    promptModel] =
                                                                value;
                                                            reset();
                                                          }),
                                                        )),
                                                  ]),
                                            group(tr('Формат перевода'), [
                                              pick<bool>(
                                                  tr('Режим перевода'),
                                                  mirror,
                                                  {
                                                    false: tr('Один столбец'),
                                                    true: tr('Зеркальная копия')
                                                  },
                                                  (v) => mirror = v),
                                              if (mirror)
                                                Text(tr(
                                                    'Текст и заголовки переводятся на месте. Для XLSX используется первый лист.')),
                                              if (!mirror)
                                                pick<int>(
                                                    tr('Исходный столбец'),
                                                    source,
                                                    cols, (v) {
                                                  source = v;
                                                  if (contextCol == v)
                                                    contextCol = -1;
                                                }),
                                              if (!mirror &&
                                                  !isMachine(provider))
                                                pick<int>(
                                                    tr('Контекст строки'),
                                                    contextCol,
                                                    {
                                                      -1: tr('Без контекста'),
                                                      for (final e
                                                          in cols.entries)
                                                        if (e.key != source)
                                                          e.key: e.value,
                                                    },
                                                    (v) => contextCol = v),
                                              pick(tr('С языка'), from,
                                                  languages, (v) => from = v),
                                              pick(tr('На язык'), to, languages,
                                                  (v) => to = v),
                                            ]),
                                            enginePanel(),
                                            if (largeRowCount != null)
                                              group(tr('Предпросмотр отключён'), [Text(previewNotice)])
                                            else
                                              group(tr('Предпросмотр'), [
                                              if (!mirror)
                                                SizedBox(
                                                    width: double.infinity,
                                                    child: Align(
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child:
                                                          OutlinedButton.icon(
                                                        onPressed: () => setState(
                                                            () => fullPreview =
                                                                !fullPreview),
                                                        icon: Icon(fullPreview
                                                            ? Icons.unfold_less
                                                            : Icons.table_view),
                                                        label: Text(fullPreview
                                                            ? tr(
                                                                'Свернуть таблицу')
                                                            : tr(
                                                                'Показать таблицу целиком')),
                                                      ),
                                                    )),
                                              if (fullPreview || mirror)
                                                SingleChildScrollView(
                                                  scrollDirection:
                                                      Axis.horizontal,
                                                  child: Table(
                                                    defaultColumnWidth:
                                                        const FixedColumnWidth(
                                                            265),
                                                    border: TableBorder.all(
                                                        color: const Color(
                                                            0xffdde6e2)),
                                                    children: [
                                                      TableRow(
                                                          decoration:
                                                              const BoxDecoration(
                                                                  color: Color(
                                                                      0xffe2f1eb)),
                                                          children: [
                                                            for (final title
                                                                in [
                                                              for (int c = 0;
                                                                  c <
                                                                      headers
                                                                          .length;
                                                                  c++)
                                                                mirror
                                                                    ? mirrorCells[
                                                                            (
                                                                          0,
                                                                          c
                                                                        )] ??
                                                                        headers[
                                                                            c]
                                                                    : headers[
                                                                        c],
                                                              if (!mirror)
                                                                '${tr('Перевод')} ($to)'
                                                            ])
                                                              Padding(
                                                                  padding:
                                                                      const EdgeInsets
                                                                          .all(
                                                                          12),
                                                                  child: Text(
                                                                      title,
                                                                      style: const TextStyle(
                                                                          fontWeight:
                                                                              FontWeight.bold))),
                                                          ]),
                                                      for (int r = page;
                                                          r < end;
                                                          r++)
                                                        TableRow(children: [
                                                          for (final value in [
                                                            for (int c = 0;
                                                                c <
                                                                    rows[r]
                                                                        .length;
                                                                c++)
                                                              mirror
                                                                  ? mirrorCells[
                                                                          (
                                                                        r + 1,
                                                                        c
                                                                      )] ??
                                                                      rows[r][c]
                                                                  : rows[r][c],
                                                            if (!mirror)
                                                              completed
                                                                      .contains(
                                                                          r)
                                                                  ? results[r]
                                                                  : tr(
                                                                      'Ожидает перевода')
                                                          ])
                                                            Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(
                                                                        12),
                                                                child:
                                                                    SelectableText(
                                                                        value)),
                                                        ]),
                                                    ],
                                                  ),
                                                )
                                              else
                                                SingleChildScrollView(
                                                  scrollDirection:
                                                      Axis.horizontal,
                                                  child: DataTable(
                                                    columns: [
                                                      for (final h in [
                                                        tr('Строка'),
                                                        tr('Оригинал'),
                                                        tr('Контекст'),
                                                        tr('Перевод'),
                                                      ])
                                                        DataColumn(
                                                            label: Text(h)),
                                                    ],
                                                    dataRowMinHeight: 48,
                                                    dataRowMaxHeight: 90,
                                                    rows: [
                                                      for (int r = page;
                                                          r < end;
                                                          r++)
                                                        DataRow(
                                                          cells: [
                                                            DataCell(Text(
                                                                '${r + 1}')),
                                                            for (final t in [
                                                              rows[r][source],
                                                              contextCol < 0
                                                                  ? ''
                                                                  : rows[r][
                                                                      contextCol],
                                                              results[r],
                                                            ])
                                                              DataCell(
                                                                SizedBox(
                                                                  width: 175,
                                                                  child:
                                                                      Tooltip(
                                                                    message: t,
                                                                    child: Text(
                                                                      t,
                                                                      maxLines:
                                                                          3,
                                                                      overflow:
                                                                          TextOverflow
                                                                              .ellipsis,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              if (visiblePictures.isNotEmpty)
                                                SizedBox(width: double.infinity, height: 88,
                                                  child: ListView.separated(
                                                    scrollDirection: Axis.horizontal,
                                                    itemCount: visiblePictures.length,
                                                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                                                    itemBuilder: (_, i) => pictureTile(visiblePictures[i]),
                                                  )),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  IconButton(
                                                    tooltip: tr('Назад'),
                                                    onPressed: page == 0
                                                        ? null
                                                        : () => setState(
                                                            () => page -= 10),
                                                    icon: const Icon(
                                                        Icons.chevron_left),
                                                  ),
                                                  Text(
                                                      '${page + 1}–$end ${tr('из')} ${rowCount}'),
                                                  IconButton(
                                                    tooltip: tr('Далее'),
                                                    onPressed: end ==
                                                            rowCount
                                                        ? null
                                                        : () => setState(
                                                            () => page += 10),
                                                    icon: const Icon(
                                                        Icons.chevron_right),
                                                  ),
                                                ],
                                              ),
                                            ]),
                                            for (int a = 0;
                                                a < agents.length;
                                                a++)
                                              agentControls(agents[a], a + 1),
                                            Padding(
                                              padding: const EdgeInsets.all(8),
                                              child: Wrap(
                                                spacing: 12,
                                                runSpacing: 8,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  OutlinedButton.icon(
                                                      onPressed: working ||
                                                              suggestion == null
                                                          ? null
                                                          : () => setState(() {
                                                                agents.add(AgentRange(
                                                                    suggestion
                                                                        .$1,
                                                                    suggestion
                                                                        .$2));
                                                              }),
                                                      icon:
                                                          const Icon(Icons.add),
                                                      label: Text(tr(
                                                          'Добавить агента'))),
                                                  OutlinedButton.icon(
                                                    onPressed: busy ||
                                                            completed.isEmpty
                                                        ? null
                                                        : googleDocument.isEmpty
                                                            ? save
                                                            : saveGoogle,
                                                    icon: const Icon(
                                                        Icons.download),
                                                    label: Text(tr(googleDocument
                                                            .isEmpty
                                                        ? 'Скачать таблицу'
                                                        : 'Сохранить в Google Таблицы')),
                                                  ),
                                                  if (savedSheet.isNotEmpty)
                                                    TextButton(
                                                        onPressed: () =>
                                                            html.window.open(
                                                                savedSheet,
                                                                '_blank'),
                                                        child: Text(tr(
                                                            'Открыть результат'))),
                                                  Text(
                                                      '${tr('Готово')} ${completed.length} ${tr('из')} ${rowCount}'),
                                                ],
                                              ),
                                            ),
                                            if (running)
                                              LinearProgressIndicator(
                                                value: completed.length /
                                                    rowCount,
                                              ),
                                          ],
                                          if (status.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.all(8),
                                              child: SelectableText(status),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
      ]),
    );
    if (!sakura) return scaffold;
    final base = Theme.of(context);
    return Theme(data: base.copyWith(
      scaffoldBackgroundColor: const Color(0xffedf4ed),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(filled: true, fillColor: const Color(0xc9f9fcf6)),
      dataTableTheme: base.dataTableTheme.copyWith(headingRowColor: const WidgetStatePropertyAll(Color(0xbad6e8da))),
      navigationBarTheme: base.navigationBarTheme.copyWith(backgroundColor: const Color(0xffe6efe7), indicatorColor: const Color(0xffcee4d5)),
    ), child: scaffold);
  }
}
