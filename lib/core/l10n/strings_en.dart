const enStrings = {
  // General
  'app_name': 'DB Linker',
  'save': 'Save',
  'cancel': 'Cancel',
  'delete': 'Delete',
  'edit': 'Edit',
  'close': 'Close',
  'copy': 'Copy',
  'copied': 'Copied to clipboard',
  'retry': 'Retry',
  'error': 'Error',
  'loading': 'Loading...',
  'no_data': 'No data',
  'settings': 'Settings',

  // Home
  'home_title': 'DB Linker',
  'no_connections': 'No connections yet',
  'no_connections_sub': 'Add your Supabase or Pinecone connection',
  'add_connection': 'Add Connection',

  // Connection form
  'add_connection_title': 'Add Connection',
  'edit_connection_title': 'Edit Connection',
  'db_type': 'Database Type',
  'connection_name': 'Connection Name',
  'connection_name_hint': 'e.g., My Project DB',
  'name_required': 'Name is required',
  'url_required': 'URL is required',
  'api_key_required': 'API key is required',
  'supabase_url': 'Supabase Project URL',
  'supabase_url_hint': 'https://xxxxx.supabase.co',
  'pinecone_host': 'Pinecone Index Host',
  'pinecone_host_hint': 'my-index-xxxxx.svc.pinecone.io',
  'anon_key': 'Anon Key',
  'api_key': 'API Key',
  'save_connection': 'Save Connection',
  'update_connection': 'Update',
  'test_connection': 'Test Connection',
  'test_success': 'Connection successful!',
  'test_failed': 'Connection failed',
  'testing': 'Testing...',

  // Connection detail
  'connection_not_found': 'Connection not found',
  'delete_connection': 'Delete Connection',
  'delete_confirm': 'Delete "{name}"? This cannot be undone.',
  'browse_tables': 'Browse Tables',
  'vector_search': 'Vector Search',
  'created': 'Created',

  // Supabase query
  'tables': 'Tables',
  'no_tables': 'No tables found',
  'select_table': 'Select a table from the left',
  'table_schema': 'Table Schema',
  'rpc_functions': 'RPC Functions',
  'total_rows': 'Total: {count} rows',
  'showing': 'Showing: {count}',
  'filters_count': '{count} filter(s)',
  'load_more': 'Load more',
  'failed_load_tables': 'Failed to load tables',

  // Filter
  'filters': 'Filters',
  'add_filter': 'Add Filter',
  'apply': 'Apply',
  'clear': 'Clear',
  'value': 'Value',

  // RPC
  'rpc_title': 'RPC Functions',
  'no_rpc': 'No RPC functions found',
  'no_rpc_desc':
      'Create Postgres functions in your Supabase project\nto see them here.',
  'functions_count': 'Functions ({count})',
  'select_function': 'Select a function from the left',
  'no_params': 'No parameters',
  'parameters': 'Parameters',
  'required_param': '(required)',
  'optional_param': '(optional)',
  'execute': 'Execute',
  'result': 'Result',

  // Pinecone
  'vector_search_title': 'Vector Search',
  'query_vector': 'Query Vector',
  'vector_hint': '[0.1, 0.2, 0.3, ...] or 0.1, 0.2, 0.3',
  'expected_dimension': 'Expected dimension: {dim}',
  'namespace': 'Namespace',
  'namespace_optional': 'Namespace (optional)',
  'all_namespaces': 'All namespaces',
  'top_k': 'Top K',
  'metadata_filter': 'Metadata Filter (optional JSON)',
  'search': 'Search',
  'enter_vector': 'Enter a vector and search',
  'no_matches': 'No matches found',
  'invalid_vector':
      'Invalid vector format. Use JSON array [1.0, 2.0, ...] or comma-separated values.',
  'dimension_mismatch':
      'Vector dimension mismatch: expected {expected}, got {got}',
  'invalid_filter': 'Invalid filter JSON.',
  'metadata': 'Metadata',
  'fields_count': '{count} fields',
  'vectors': '{count} vectors',
  'namespaces_count': '{count} namespace(s)',

  // Onboarding
  'skip': 'Skip',
  'next': 'Next',
  'get_started': 'Get Started',
  'welcome_subtitle': 'Connect your databases\nand explore data in one place',
  'how_it_works': 'How it works',
  'how_it_works_sub': 'URL and Key only. That\'s it.',
  'step1_title': 'Add Connection',
  'step1_desc': 'Enter your database URL and API Key',
  'step2_title': 'Auto Discovery',
  'step2_desc':
      'Tables, columns, types, and functions\nare detected automatically',
  'step3_title': 'Query & Search',
  'step3_desc':
      'Browse data, filter, sort, and\ncall functions — no code needed',
  'supabase_credentials': 'Where to find your credentials',
  'supabase_cred1': 'Go to your Supabase Dashboard',
  'supabase_cred2': 'Settings > API',
  'supabase_cred3': 'Copy "Project URL" and "anon public" key',
  'supabase_auto': 'What gets auto-discovered',
  'supabase_auto1': 'All tables',
  'supabase_auto2': 'Column names & types',
  'supabase_auto3': 'RPC functions & parameters',
  'supabase_auto4': 'Primary keys',
  'supabase_can_do': 'What you can do',
  'supabase_do1': 'Browse table data with pagination',
  'supabase_do2': 'Filter by any column (=, >, <, contains...)',
  'supabase_do3': 'Sort by clicking column headers',
  'supabase_do4': 'Run RPC functions with auto-generated forms',
  'supabase_note': 'Only tables and functions exposed via PostgREST are visible.',
  'pinecone_credentials': 'Where to find your credentials',
  'pinecone_cred1': 'Go to Pinecone Console',
  'pinecone_cred2': 'Select your index > copy the "Host" URL',
  'pinecone_cred3': 'API Keys section > copy your API key',
  'pinecone_auto': 'What gets auto-discovered',
  'pinecone_auto1': 'Vector dimension (e.g., 1536D)',
  'pinecone_auto2': 'All namespaces & vector counts',
  'pinecone_auto3': 'Total vector count',
  'pinecone_search': 'How to search',
  'pinecone_search1': 'Paste a vector as JSON array or comma-separated',
  'pinecone_search2': 'Set Top K, namespace, and metadata filters',
  'pinecone_search3': 'Get similarity-ranked results with scores',
  'pinecone_tip':
      'Tip: You can get embedding vectors from OpenAI, Cohere, or any embedding API and paste them here to search.',

  // Settings
  'language': 'Language',
  'english': 'English',
  'korean': '한국어',
  'chinese': '中文',
  'russian': 'Русский',
  'spanish': 'Español',
  'japanese': '日本語',
  'appearance': 'Appearance',
  'about': 'About',
  'version': 'Version',
  'general': 'General',
  'show_onboarding': 'Show Onboarding Again',
  'configured': 'Configured',
  'not_set_optional': 'Not set (optional)',
  'api_settings': 'API Settings',
  'embedding_api_setup': 'Embedding API Setup',
  'llm_api_setup': 'LLM API Setup',
  'terms_disclaimer': 'Terms & Disclaimer',
  'terms_no_collection_title': 'No Data Collection',
  'terms_no_collection_body': 'Nothing is collected by the developer. Data goes only to the services you connect (your database, and the AI providers you set up).',
  'terms_user_responsibility_title': 'User Responsibility',
  'terms_user_responsibility_body':
      'You are responsible for managing your own API keys and database credentials. Do not share your device with untrusted parties while credentials are stored.',
  'terms_security_title': 'Security',
  'terms_security_body':
      'API keys are stored using OS-level encrypted storage (iOS Keychain / Android EncryptedSharedPreferences). However, no system is 100% secure.',

  // Chat
  'chat': 'Chat',
  'chat_with_db': 'Chat with DB',
  'run': 'Run',
  'run_func_confirm': 'Run "{name}"?',
  'no_params_dot': 'No parameters.',

  // Connection detail
  'text_search': 'Text Search',

  // Shell dialog
  'add_shortcut': 'Add Shortcut',
  'delete_shortcut': 'Delete Shortcut',
  'delete_shortcut_confirm': 'Delete "{name}"?',
  'add': 'Add',
  'label_field': 'Label',
  'label_hint': 'e.g., Users',
  'command_field': 'Command',
  'command_hint': 'e.g., SELECT * FROM users LIMIT 10',

  // Terms (onboarding)
  'terms_of_use': 'Terms of Use',
  'terms_local_title': 'Local Storage',
  'terms_local_desc': 'Connections and API keys are stored on your device. They are sent only to the services you connect.',
  'terms_no_server_title': 'No Server',
  'terms_no_server_desc':
      'DB Linker has no server. The app communicates only with URLs you provide.',
  'terms_security_resp_title': 'Security Responsibility',
  'terms_security_resp_desc':
      'You are responsible for managing your API keys and database access. The developer is not liable for key leaks or data loss.',
  'terms_external_api_title': 'External API Calls',
  'terms_external_api_desc':
      'When using external services (OpenAI, Supabase, Pinecone), their terms and pricing apply.',
  'terms_ai_data_title': 'Data Sent to AI',
  'terms_ai_data_desc': 'When using AI chat, your questions, the chat history, table and column names, and Pinecone search result metadata are sent to the AI provider you set up.',
    'ai_consent_title': 'Send data to your AI provider?',
    'ai_consent_body': 'Your questions, chat history, table and column names and, for Pinecone, search result metadata are sent to the AI provider whose API key and address you entered. Do not include personal or sensitive data.',
    'ai_consent_agree': 'Agree',
    'report_answer': 'Report this answer',
    'privacy_policy': 'Privacy Policy',
  'terms_disclaimer_title': 'Disclaimer',
  'terms_disclaimer_desc':
      'You are solely responsible for all database operations (read, write, delete) performed through this app.',
  'terms_privacy_title': 'Privacy',
  'terms_privacy_desc': 'The developer does not collect personal data. When you use AI chat, your questions and related data go to the AI provider you set up.',
  'terms_agree': 'I have read and agree to the above',

  // Setup pages
  'embedding_setup_title': 'Embedding API Setup',
  'embedding_setup_desc':
      'Used for Supabase & Pinecone text search.\nYou can change this later in Settings.',
  'custom_api': 'Custom API',
  'model': 'Model',
  'optional_skip_note': 'Optional. You can skip this and still use the app.',
  'llm_setup_title': 'LLM API Setup (Chatbot)',
  'llm_setup_desc':
      'Used for DB chatbot.\nYou can change this later in Settings.',

  // Shell
  'shell': 'Shell',
  'shell_clear': 'Clear',
  'shell_refresh_cache': 'Refresh cache',
  'shell_cache_cleared': 'Cache cleared.',
  'shell_executing': 'Executing...',
  'shell_hint': 'Type a command...',
  'shell_history': 'Command History',

  // CRUD
  'insert_row': 'Insert Row',
  'edit_row': 'Edit Row',
  'delete_row': 'Delete this row? This cannot be undone.',
  'delete_row_title': 'Delete Row',
  'insert_success': 'Row inserted successfully',
  'update_success': 'Row updated successfully',
  'delete_success': 'Row deleted successfully',
  'insert': 'Insert',
  'update': 'Update',
  'column': 'Column',

  // Export
  'export_markdown': 'Copy as Markdown',
  'export': 'Export',

  // Health check
  'connection_online': 'Online',
  'connection_offline': 'Offline',
  'checking': 'Checking...',
  'check_connection': 'Check Connection',

  // LLM provider
  'llm_provider': 'LLM Provider',
  'anthropic': 'Anthropic (Claude)',
  'openai_compatible': 'OpenAI Compatible',
  'anthropic_api_key': 'Anthropic API Key',
  'anthropic_model': 'Anthropic Model',

  // Chat
  'chat_history_cleared': 'Chat history cleared',
  'pinecone_chat_title': 'Ask Pinecone',
  'pinecone_chat_hint': 'Describe what you are looking for...',
  'pinecone_chat_desc':
      'Type a natural language query to search for similar vectors.',
  'pinecone_no_embedding':
      'Embedding API not configured. Go to Settings > Embedding API Setup.',
  'top_results': 'Top {k} results',

  // Theme
  'theme_mode': 'Theme',
  'theme_light': 'Light',
  'theme_dark': 'Dark',
  'theme_system': 'System Default',

  // Groups
  'group': 'Group',
  'set_group': 'Set Group',
  'group_name_hint': 'e.g., Production',
  'ungrouped': 'Ungrouped',
  'remove_from_group': 'Remove from Group',

  // Chart
  'chart_view': 'Chart',
  'table_view': 'Table',
  'chart_no_numeric': 'No numeric columns to visualize',
};
