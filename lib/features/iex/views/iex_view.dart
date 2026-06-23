import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/elixir_execution_service.dart';

class TerminalLog {
  final String prompt;
  final String input;
  final String output;
  final String error;
  final bool isPending;

  const TerminalLog({
    required this.prompt,
    required this.input,
    required this.output,
    required this.error,
    this.isPending = false,
  });
}

// Log state notifier for Terminal UI
final iexLogsProvider = NotifierProvider<IexLogsNotifier, List<TerminalLog>>(() {
  return IexLogsNotifier();
});

class IexLogsNotifier extends Notifier<List<TerminalLog>> {
  @override
  List<TerminalLog> build() {
    return const [
      TerminalLog(
        prompt: '',
        input: '',
        output: 'Erlang/OTP 26 [erts-14.0] [source] [64-bit] [smp:8:8]\nInteractive Elixir (1.15.0) - Press Clear to clean logs',
        error: '',
      )
    ];
  }

  final _service = ElixirExecutionService();

  Future<void> submitCode(String code) async {
    final currentSessionCount = state.where((element) => element.prompt.isNotEmpty).length + 1;
    final promptStr = 'iex($currentSessionCount)>';

    final pendingLog = TerminalLog(
      prompt: promptStr,
      input: code,
      output: '',
      error: '',
      isPending: true,
    );

    state = [...state, pendingLog];

    final result = await _service.executeCode(code);

    // Replace pending log with output
    state = state.map((log) {
      if (log.prompt == promptStr && log.isPending) {
        return TerminalLog(
          prompt: promptStr,
          input: code,
          output: result.output,
          error: result.error,
          isPending: false,
        );
      }
      return log;
    }).toList();
  }

  void clearLogs() {
    _service.resetSession();
    state = const [
      TerminalLog(
        prompt: '',
        input: '',
        output: 'Interactive Elixir (1.15.0) - logs cleared',
        error: '',
      )
    ];
  }

  void resetSession() {
    _service.resetSession();
    state = const [
      TerminalLog(
        prompt: '',
        input: '',
        output: 'Interactive Elixir (1.15.0) - session restarted',
        error: '',
      )
    ];
  }
}

class IexView extends ConsumerStatefulWidget {
  const IexView({super.key});

  @override
  ConsumerState<IexView> createState() => _IexViewState();
}

class _IexViewState extends ConsumerState<IexView> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final logs = ref.watch(iexLogsProvider);
    final notifier = ref.read(iexLogsProvider.notifier);
    final currentSessionCount = logs.where((element) => element.prompt.isNotEmpty).length + 1;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Terminal Title Header Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Colors.redAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Colors.amberAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Colors.greenAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'iex - Interactive Elixir',
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Courier New',
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.cleaning_services_outlined, color: AppTheme.textSecondary, size: 20),
                          onPressed: () {
                            notifier.clearLogs();
                            _scrollToBottom();
                          },
                          tooltip: 'Clear Console',
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh, color: AppTheme.textSecondary, size: 20),
                          onPressed: () {
                            notifier.resetSession();
                            _scrollToBottom();
                          },
                          tooltip: 'Restart Session',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(color: Color(0xFF2C2454), height: 1),

              // Console Log Body
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF2C2454)),
                  ),
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    itemCount: logs.length,
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (log.prompt.isNotEmpty) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${log.prompt} ',
                                  style: const TextStyle(
                                    color: AppTheme.accentPurple,
                                    fontFamily: 'Courier New',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    log.input,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'Courier New',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (log.isPending) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 6.0),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.neonGreen,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Compiling remotely...',
                                    style: TextStyle(
                                      color: Colors.white30,
                                      fontFamily: 'Courier New',
                                      fontSize: 12,
                                    ),
                                  )
                                ],
                              ),
                            ),
                          ] else ...[
                            if (log.output.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4.0),
                                child: Text(
                                  log.output,
                                  style: const TextStyle(
                                    color: AppTheme.neonGreen,
                                    fontFamily: 'Courier New',
                                  ),
                                ),
                              ),
                            if (log.error.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4.0),
                                child: Text(
                                  log.error,
                                  style: const TextStyle(
                                    color: AppTheme.errorRed,
                                    fontFamily: 'Courier New',
                                  ),
                                ),
                              ),
                          ],
                          const SizedBox(height: 8),
                        ],
                      );
                    },
                  ),
                ),
              ),

              // Helper shortcuts row for ease of typing symbols on mobile
              Container(
                height: 40,
                color: AppTheme.darkCard.withOpacity(0.4),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _buildShortcutButton('|'),
                    _buildShortcutButton('^'),
                    _buildShortcutButton(':'),
                    _buildShortcutButton('{'),
                    _buildShortcutButton('}'),
                    _buildShortcutButton('['),
                    _buildShortcutButton(']'),
                    _buildShortcutButton('()'),
                    _buildShortcutButton('defmodule'),
                    _buildShortcutButton('fn ->'),
                    _buildShortcutButton('self()'),
                  ],
                ),
              ),

              // Shell Input Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                color: AppTheme.darkCard,
                child: Row(
                  children: [
                    Text(
                      'iex($currentSessionCount)> ',
                      style: const TextStyle(
                        color: AppTheme.accentPurple,
                        fontFamily: 'Courier New',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        focusNode: _focusNode,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Courier New',
                        ),
                        cursorColor: AppTheme.neonGreen,
                        decoration: const InputDecoration(
                          hintText: 'Enter Elixir code...',
                          hintStyle: TextStyle(color: Colors.white24, fontSize: 14),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onSubmitted: (value) {
                          if (value.trim().isNotEmpty) {
                            notifier.submitCode(value.trim());
                            _inputController.clear();
                            _scrollToBottom();
                            // Keep focus
                            _focusNode.requestFocus();
                          }
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send, color: AppTheme.neonGreen),
                      onPressed: () {
                        final val = _inputController.text.trim();
                        if (val.isNotEmpty) {
                          notifier.submitCode(val);
                          _inputController.clear();
                          _scrollToBottom();
                          _focusNode.requestFocus();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShortcutButton(String symbol) {
    return TextButton(
      style: TextButton.styleFrom(
        minimumSize: Size.zero,
        padding: const EdgeInsets.symmetric(horizontal: 14),
      ),
      onPressed: () {
        final text = _inputController.text;
        final selection = _inputController.selection;
        final insertion = symbol == '()' ? '()' : symbol;
        
        final newText = text.replaceRange(
          selection.start >= 0 ? selection.start : text.length,
          selection.end >= 0 ? selection.end : text.length,
          insertion,
        );
        
        _inputController.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(
            offset: (selection.start >= 0 ? selection.start : text.length) + insertion.length,
          ),
        );
        _focusNode.requestFocus();
      },
      child: Text(
        symbol,
        style: const TextStyle(
          color: Colors.white70,
          fontFamily: 'Courier New',
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
