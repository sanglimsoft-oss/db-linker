import '../../core/utils/secure_url.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../core/l10n/app_strings.dart';
import '../../models/db_connection.dart';
import '../../providers/connection_provider.dart';
import '../../providers/locale_provider.dart';
import '../../core/theme/app_sizes.dart';

class AddConnectionScreen extends ConsumerStatefulWidget {
  final String? editConnectionId;

  const AddConnectionScreen({super.key, this.editConnectionId});

  @override
  ConsumerState<AddConnectionScreen> createState() =>
      _AddConnectionScreenState();
}

class _AddConnectionScreenState extends ConsumerState<AddConnectionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _urlController = TextEditingController();
  final _apiKeyController = TextEditingController();
  DbType _dbType = DbType.supabase;
  bool _isLoading = false;
  bool _obscureApiKey = true;
  bool _isTesting = false;
  String? _testResult;
  bool? _testSuccess;

  bool get _isEditing => widget.editConnectionId != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _loadExistingConnection();
    }
  }

  Future<void> _loadExistingConnection() async {
    final repo = ref.read(connectionRepositoryProvider);
    final conn = repo.getById(widget.editConnectionId!);
    if (conn != null) {
      _nameController.text = conn.name;
      _urlController.text = conn.hostUrl;
      _dbType = conn.dbType;
      final apiKey = await repo.getApiKey(conn.id);
      if (apiKey != null) {
        _apiKeyController.text = apiKey;
      }
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    final url = _urlController.text.trim();
    final key = _apiKeyController.text.trim();
    if (url.isEmpty || key.isEmpty) {
      setState(() {
        _testSuccess = false;
        _testResult = tr('url_required');
      });
      return;
    }

    setState(() {
      _isTesting = true;
      _testResult = null;
      _testSuccess = null;
    });

    final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8)));
    try {
      if (_dbType == DbType.supabase) {
        final response = await dio.get(
          '$url/rest/v1/',
          options: Options(
            headers: {'apikey': key, 'Authorization': 'Bearer $key'},
          ),
        );
        if (response.statusCode == 200 && response.data is Map) {
          final paths = (response.data['paths'] as Map?)?.keys ?? [];
          final tableCount = paths
              .where(
                (p) => p.toString() != '/' && !p.toString().startsWith('/rpc/'),
              )
              .length;
          setState(() {
            _testSuccess = true;
            _testResult =
                '${tr('test_success')} ($tableCount ${tr('tables').toLowerCase()})';
          });
        } else {
          setState(() {
            _testSuccess = false;
            _testResult = tr('test_failed');
          });
        }
      } else {
        final host = secureUrl(url.startsWith('http') ? url : 'https://$url');
        final response = await dio.post(
          '$host/describe_index_stats',
          data: {},
          options: Options(
            headers: {'Api-Key': key, 'Content-Type': 'application/json'},
          ),
        );
        if (response.statusCode == 200) {
          final count = response.data['totalVectorCount'] ?? 0;
          final dim = response.data['dimension'];
          setState(() {
            _testSuccess = true;
            _testResult =
                '${tr('test_success')} ($count vectors${dim != null ? ', ${dim}D' : ''})';
          });
        }
      }
    } on DioException catch (e) {
      setState(() {
        _testSuccess = false;
        _testResult = '${tr('test_failed')}: ${e.message ?? e.type.name}';
      });
    } catch (e) {
      setState(() {
        _testSuccess = false;
        _testResult = '${tr('test_failed')}: $e';
      });
    } finally {
      dio.close();
      if (mounted) setState(() => _isTesting = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final notifier = ref.read(connectionsProvider.notifier);
      if (_isEditing) {
        await notifier.update(
          id: widget.editConnectionId!,
          name: _nameController.text.trim(),
          hostUrl: secureUrl(_urlController.text),
          apiKey: _apiKeyController.text.trim(),
        );
      } else {
        await notifier.add(
          name: _nameController.text.trim(),
          dbType: _dbType,
          hostUrl: secureUrl(_urlController.text),
          apiKey: _apiKeyController.text.trim(),
        );
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${tr('error')}: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? tr('edit_connection_title') : tr('add_connection_title'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // DB Type
              if (!_isEditing) ...[
                Text(
                  tr('db_type'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                SegmentedButton<DbType>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: DbType.supabase,
                      label: Text('Supabase'),
                    ),
                    ButtonSegment(
                      value: DbType.pinecone,
                      label: Text('Pinecone'),
                    ),
                  ],
                  selected: {_dbType},
                  onSelectionChanged: (s) => setState(() => _dbType = s.first),
                ),
                const SizedBox(height: 24),
              ],

              // Name
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: tr('connection_name'),
                  hintText: tr('connection_name_hint'),
                  prefixIcon: const Icon(Icons.label_outline),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? tr('name_required')
                    : null,
              ),
              const SizedBox(height: 16),

              // URL
              TextFormField(
                controller: _urlController,
                decoration: InputDecoration(
                  labelText: _dbType == DbType.supabase
                      ? tr('supabase_url')
                      : tr('pinecone_host'),
                  hintText: _dbType == DbType.supabase
                      ? tr('supabase_url_hint')
                      : tr('pinecone_host_hint'),
                  prefixIcon: const Icon(Icons.link),
                ),
                keyboardType: TextInputType.url,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? tr('url_required') : null,
              ),
              const SizedBox(height: 16),

              // API Key
              TextFormField(
                controller: _apiKeyController,
                decoration: InputDecoration(
                  labelText: _dbType == DbType.supabase
                      ? tr('anon_key')
                      : tr('api_key'),
                  helperText: _dbType == DbType.supabase
                      ? 'Supabase Dashboard > Settings > API'
                      : 'Pinecone Console > API Keys',
                  helperMaxLines: 1,
                  prefixIcon: const Icon(Icons.key),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureApiKey ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () =>
                        setState(() => _obscureApiKey = !_obscureApiKey),
                  ),
                ),
                obscureText: _obscureApiKey,
                maxLines: 1,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? tr('api_key_required')
                    : null,
              ),
              const SizedBox(height: 16),

              // Test connection
              OutlinedButton.icon(
                onPressed: _isTesting ? null : _testConnection,
                icon: _isTesting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.wifi_tethering),
                label: Text(_isTesting ? tr('testing') : tr('test_connection')),
              ),

              if (_testResult != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _testSuccess == true
                          ? const Color(0xFF16A34A).withValues(alpha: 0.08)
                          : Theme.of(
                              context,
                            ).colorScheme.errorContainer.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(AppSizes.corner8),
                      border: Border.all(
                        color: _testSuccess == true
                            ? const Color(0xFF16A34A).withValues(alpha: 0.3)
                            : Theme.of(
                                context,
                              ).colorScheme.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _testSuccess == true
                              ? Icons.check_circle
                              : Icons.error,
                          size: 18,
                          color: _testSuccess == true
                              ? const Color(0xFF16A34A)
                              : Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _testResult!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 24),

              // Save
              FilledButton.icon(
                onPressed: _isLoading ? null : _save,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _isEditing ? tr('update_connection') : tr('save_connection'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
