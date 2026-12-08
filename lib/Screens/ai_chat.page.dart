
import 'dart:convert';
import 'package:file_selector/file_selector.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class AIChatPage extends StatefulWidget {
  const AIChatPage({super.key});

  @override
  State<AIChatPage> createState() => _AIChatPageState();
}

class _AIChatPageState extends State<AIChatPage> {
  // ==============================
  // THEME
  // ==============================

  static const Color primary = Color(0xFF103D32);
  static const Color accent = Color(0xFF16805D);
  static const Color background = Color(0xFFF5F7F6);
  static const Color textDark = Color(0xFF172B24);
  static const Color textMuted = Color(0xFF75837D);
  static const Color borderColor = Color(0xFFE1E8E4);
  static const Color lightGreen = Color(0xFFE5F1EB);

  // ==============================
  // CONTROLLERS
  // ==============================

  final TextEditingController _controller =
      TextEditingController();

  final ScrollController _scrollController =
      ScrollController();

  final List<Map<String, dynamic>> _messages = [];

  bool _isLoading = false;
  bool _uploading = false;
  String? _documentId;
  String? _documentName;
  int _pages = 0;
  static const String api = 'http://127.0.0.1:8000';

  int _progress = 0;
  String _status = '';
  bool _ready = false;

  Future<void> _uploadPdf() async {
    if (_uploading || _isLoading) return;
    setState(() => _uploading = true);
    bool started = false;
    try {
      final file = await openFile(acceptedTypeGroups: [
        const XTypeGroup(label: 'PDF', extensions: ['pdf'], mimeTypes: ['application/pdf']),
      ]);
      if (file == null || !mounted) return;
      if (await file.length() > 100 * 1024 * 1024) {
        throw Exception('PDF limité à 100 Mo.');
      }
      if (!mounted) return;
      started = true;
      setState(() {
        _ready = false;
        _documentId = null;
        _documentName = file.name;
        _progress = 0;
        _status = 'Envoi du PDF...';
        _messages.clear();
      });
      final request = http.MultipartRequest('POST', Uri.parse('$api/upload'));
      request.files.add(http.MultipartFile.fromBytes('file', await file.readAsBytes(), filename: file.name));
      final response = await (() async {
        return http.Response.fromStream(await request.send());
      })().timeout(const Duration(minutes: 5));
      var data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode != 202 && response.statusCode != 200) {
        throw Exception(data['detail'] ?? 'Import impossible');
      }
      final id = data['document_id'] as String;
      while (mounted) {
        final state = data['status']?.toString() ?? '';
        setState(() {
          _documentId = id;
          _documentName = data['filename']?.toString() ?? file.name;
          _pages = (data['pages'] as num).toInt();
          _progress = (data['progress'] as num).toInt().clamp(0, 100).toInt();
          _status = data['message']?.toString() ?? state;
          _ready = state == 'ready';
        });
        if (state == 'ready') break;
        if (state == 'error') throw Exception(_status);
        await Future<void>.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        final poll = await http.get(Uri.parse('$api/status/$id')).timeout(const Duration(seconds: 30));
        data = jsonDecode(utf8.decode(poll.bodyBytes));
        if (poll.statusCode != 200) throw Exception(data['detail'] ?? 'Suivi impossible');
      }
    } catch (e) {
      if (!mounted) return;
      if (started) {
        setState(() {
          _ready = false;
          _status = 'Échec du suivi ou du traitement : $e';
        });
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Import : $e')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Widget _documentBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_ready ? Icons.check_circle_outline : Icons.picture_as_pdf_outlined, color: accent),
          const SizedBox(width: 12),
          Expanded(child: Text(_documentName ?? 'Importez la brochure EMSI (PDF)',
              style: const TextStyle(color: primary, fontWeight: FontWeight.w600))),
          if (_uploading) Text('$_progress %', style: const TextStyle(color: accent, fontWeight: FontWeight.bold))
          else IconButton(tooltip: 'Importer un PDF', onPressed: _isLoading ? null : _uploadPdf, icon: const Icon(Icons.upload_file, color: accent)),
        ]),
        if (_documentName != null) ...[
          const SizedBox(height: 8),
          LinearProgressIndicator(value: _progress / 100, color: accent, backgroundColor: lightGreen),
          const SizedBox(height: 6),
          Text(_ready ? 'Document prêt · $_pages pages' : _status,
              style: TextStyle(color: !_uploading && !_ready ? Colors.red : textMuted, fontSize: 12)),
        ],
      ]),
    );
  }


  // ==============================
  // BACKEND FASTAPI
  // ==============================

  Future<void> _askQuestion() async {
    final question = _controller.text.trim();

    if (question.isEmpty || _isLoading || _uploading) return;
    if (_documentId == null || !_ready) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Importez la brochure et terminez son indexation avant de poser une question.')));
      return;
    }

    setState(() {
      _isLoading = true;

      _messages.add({
        'role': 'user',
        'text': question,
        'sources': <dynamic>[],
      });
    });

    _controller.clear();
    _scrollToBottom();

    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/chat'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'question': question,
          'document_id': _documentId,
        }),
      ).timeout(
        const Duration(minutes: 25),
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Erreur HTTP ${response.statusCode}: '
          '${response.body}',
        );
      }

      final data = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      if (data is! Map<String, dynamic>) {
        throw const FormatException(
          'Réponse JSON invalide',
        );
      }

      final sources = data['sources'] is List
          ? List<dynamic>.from(data['sources'])
          : <dynamic>[];

      if (!mounted) return;

      setState(() {
        _messages.add({
          'role': 'assistant',
          'text': data['answer']?.toString() ??
              'Aucune réponse disponible.',
          'sources': sources,
        });
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _messages.add({
          'role': 'assistant',
          'text':
              'Impossible de récupérer la réponse.\n'
              'Vérifiez que le backend FastAPI '
              'et Ollama sont démarrés.\n\n'
              'Détails : $e',
          'sources': <dynamic>[],
          'error': true,
        });
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        _scrollToBottom();
      }
    }
  }

  // ==============================
  // SCROLL AUTOMATIQUE
  // ==============================

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_scrollController.hasClients) {
        return;
      }

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  // ==============================
  // NOUVELLE CONVERSATION
  // ==============================

  Future<void> _newConversation() async {
    if (_isLoading || _uploading) return;

    if (_messages.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Nouvelle conversation',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Voulez-vous effacer les messages '
            'de la conversation actuelle ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Annuler',
                style: TextStyle(color: textMuted),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: primary,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Confirmer'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _messages.clear();
      _controller.clear();
    });
  }

  // ==============================
  // COPIER UNE REPONSE
  // ==============================

  Future<void> _copyMessage(String text) async {
    try {
      await Clipboard.setData(
        ClipboardData(text: text),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: const Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                color: Colors.white,
              ),
              SizedBox(width: 10),
              Text('Réponse copiée'),
            ],
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de copier.'),
        ),
      );
    }
  }

  void _sendSuggestion(String question) {
    if (_isLoading || _uploading) return;

    _controller.text = question;
    _askQuestion();
  }

  // ==============================
  // AVATAR ASSISTANT
  // ==============================

  Widget _assistantAvatar({
    double size = 42,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        Icons.smart_toy_outlined,
        color: primary,
        size: size * 0.55,
      ),
    );
  }

  // ==============================
  // APP BAR
  // ==============================

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      elevation: 0,
      toolbarHeight: 82,
      titleSpacing: 0,
      title: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.12,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.smart_toy_outlined,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'EMSI AI Assistant',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 19,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Assistant documentaire multimodal',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFFA7DCC3),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: IconButton(
            tooltip: 'Nouvelle conversation',
            onPressed:
                (_isLoading || _uploading) ? null : _newConversation,
            icon: const Icon(
              Icons.add_comment_outlined,
              size: 25,
            ),
          ),
        ),
      ],
    );
  }

  // ==============================
  // SUGGESTION DE QUESTION
  // ==============================

  Widget _buildSuggestion(
    IconData icon,
    String title,
    String question,
  ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: (_isLoading || _uploading)
            ? null
            : () => _sendSuggestion(question),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: lightGreen,
                  borderRadius:
                      BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: accent,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: textDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_outward_rounded,
                color: textMuted,
                size: 19,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==============================
  // ECRAN DE BIENVENUE
  // ==============================

  Widget _buildWelcome() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 560,
          ),
          child: Column(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      primary,
                      accent,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius:
                      BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(
                        alpha: 0.15,
                      ),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 48,
                ),
              ),

              const SizedBox(height: 28),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: lightGreen,
                  borderRadius:
                      BorderRadius.circular(30),
                ),
                child: const Text(
                  'ASSISTANT INTELLIGENT',
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'Comment puis-je vous aider ?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textDark,
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Posez vos questions et obtenez des '
                'réponses basées sur vos documents.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textMuted,
                  fontSize: 15,
                  height: 1.6,
                ),
              ),

              const SizedBox(height: 34),

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'SUGGESTIONS',
                  style: TextStyle(
                    color: textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
              ),

              const SizedBox(height: 12),
_buildSuggestion(
  Icons.school_outlined,
  'Compréhension du texte',
  'En quelle année l’EMSI a-t-elle été créée et dans quelle ville ?',
),

const SizedBox(height: 10),

_buildSuggestion(
  Icons.location_city_outlined,
  'Tableaux et schémas',
  'D’après le schéma des formations, combien de filières principales sont présentées et lesquelles ?',
),

const SizedBox(height: 10),

_buildSuggestion(
  Icons.assignment_outlined,
  'Images et infographies',
  'D’après l’infographie, combien y a-t-il de campus, de centres de carrières et d’élèves ingénieurs en formation ?',
),
              
        
            ],
          ),
        ),
      ),
    );
  }

  // ==============================
  // SOURCES DOCUMENTAIRES
  // ==============================

  Widget _buildSources(List<dynamic> sources) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.library_books_outlined,
                color: accent,
                size: 19,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Sources documentaires',
                  style: TextStyle(
                    color: primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: lightGreen,
                  borderRadius:
                      BorderRadius.circular(8),
                ),
                child: Text(
                  '${sources.length}',
                  style: const TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          for (final source in sources)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: accent,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      source.toString(),
                      style: const TextStyle(
                        color: textDark,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ==============================
  // MESSAGE UTILISATEUR
  // ==============================

  Widget _buildUserMessage(String text) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 650,
        ),
        margin: const EdgeInsets.symmetric(
          vertical: 14,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        decoration: const BoxDecoration(
          color: primary,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
            bottomLeft: Radius.circular(22),
            bottomRight: Radius.circular(5),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.person_outline,
                  size: 16,
                  color: Color(0xFFA7DCC3),
                ),
                SizedBox(width: 6),
                Text(
                  'Vous',
                  style: TextStyle(
                    color: Color(0xFFA7DCC3),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==============================
  // MESSAGE ASSISTANT
  // ==============================

  Widget _buildAssistantMessage(
    String text,
    List<dynamic> sources,
    bool isError,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 14,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _assistantAvatar(),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding:
                      EdgeInsets.only(bottom: 10),
                  child: Text(
                    'EMSI AI Assistant',
                    style: TextStyle(
                      color: primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isError
                        ? const Color(0xFFFFF1F0)
                        : Colors.white,
                    borderRadius:
                        BorderRadius.circular(20),
                    border: Border.all(
                      color: isError
                          ? const Color(0xFFF4C7C3)
                          : borderColor,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      if (isError) ...[
                        const Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Colors.red,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Erreur de connexion',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontWeight:
                                      FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],

                      SelectableText(
                        text,
                        style: const TextStyle(
                          color: textDark,
                          fontSize: 15,
                          height: 1.7,
                        ),
                      ),

                      if (sources.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildSources(sources),
                      ],

                      if (!isError) ...[
                        const SizedBox(height: 12),
                        const Divider(
                          color: borderColor,
                        ),
                        Align(
                          alignment:
                              Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              _copyMessage(text);
                            },
                            icon: const Icon(
                              Icons.content_copy,
                              size: 16,
                            ),
                            label: const Text(
                              'Copier',
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor:
                                  textMuted,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================
  // AFFICHAGE DES MESSAGES
  // ==============================

  Widget _buildMessage(
    Map<String, dynamic> message,
  ) {
    final isUser = message['role'] == 'user';

    final text =
        message['text']?.toString() ?? '';

    final sources =
        message['sources'] as List<dynamic>? ??
            <dynamic>[];

    final isError = message['error'] == true;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: 0,
        end: 1,
      ),
      duration: const Duration(milliseconds: 300),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - value)),
            child: child,
          ),
        );
      },
      child: isUser
          ? _buildUserMessage(text)
          : _buildAssistantMessage(
              text,
              sources,
              isError,
            ),
    );
  }

  // ==============================
  // INDICATEUR DE CHARGEMENT
  // ==============================

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 16,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          _assistantAvatar(),

          const SizedBox(width: 12),

          Expanded(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(
                  color: borderColor,
                ),
                borderRadius:
                    BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child:
                            CircularProgressIndicator(
                          color: accent,
                          strokeWidth: 2,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Analyse de votre question...',
                          style: TextStyle(
                            color: primary,
                            fontSize: 13,
                            fontWeight:
                                FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Recherche documentaire et '
                    'génération de la réponse.',
                    style: TextStyle(
                      color: textMuted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==============================
  // LISTE DES CONVERSATIONS
  // ==============================

  Widget _buildConversation() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 20,
      ),
      itemCount:
          _messages.length + (_isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 900,
            ),
            child: index == _messages.length
                ? _buildLoading()
                : _buildMessage(_messages[index]),
          ),
        );
      },
    );
  }

  // ==============================
  // ZONE DE SAISIE
  // ==============================

  Widget _buildInput() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: background,
        border: Border(
          top: BorderSide(color: borderColor),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 940,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                16, 14, 16, 12,
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.circular(22),
                      border: Border.all(
                        color: borderColor,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: 0.035,
                          ),
                          blurRadius: 20,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            enabled: !_isLoading && !_uploading,
                            minLines: 1,
                            maxLines: 5,
                            textInputAction:
                                TextInputAction.send,
                            onSubmitted: (_) {
                              _askQuestion();
                            },
                            cursorColor: accent,
                            style: const TextStyle(
                              color: textDark,
                              fontSize: 15,
                            ),
                            decoration:
                                const InputDecoration(
                              hintText:
                                  'Écrivez votre question...',
                              hintStyle: TextStyle(
                                color: textMuted,
                                fontSize: 14,
                              ),
                              contentPadding:
                                  EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 16,
                              ),
                              border: InputBorder.none,
                              enabledBorder:
                                  InputBorder.none,
                              focusedBorder:
                                  InputBorder.none,
                            ),
                          ),
                        ),

                        const SizedBox(width: 8),

                        ValueListenableBuilder<
                            TextEditingValue>(
                          valueListenable: _controller,
                          builder: (
                            context,
                            value,
                            child,
                          ) {
                            final canSend =
                                value.text.trim()
                                    .isNotEmpty &&
                                !_isLoading && !_uploading && _ready;

                            return AnimatedContainer(
                              duration: const Duration(
                                milliseconds: 200,
                              ),
                              decoration: BoxDecoration(
                                color: canSend
                                    ? primary
                                    : lightGreen,
                                borderRadius:
                                    BorderRadius.circular(
                                  14,
                                ),
                              ),
                              child: IconButton(
                                tooltip: 'Envoyer',
                                onPressed: canSend
                                    ? _askQuestion
                                    : null,
                                padding:
                                    const EdgeInsets.all(
                                  14,
                                ),
                                icon: Icon(
                                  Icons.arrow_upward_rounded,
                                  color: canSend
                                      ? Colors.white
                                      : textMuted,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'FastAPI  ·  Ollama  ·  RAG',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textMuted,
                      fontSize: 11,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==============================
  // DISPOSE
  // ==============================

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ==============================
  // INTERFACE PRINCIPALE
  // ==============================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _documentBar(),
          Expanded(
            child: _messages.isEmpty
                ? _buildWelcome()
                : _buildConversation(),
          ),
          _buildInput(),
        ],
      ),
    );
  }
}
