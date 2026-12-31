import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import '../../constants.dart';
import '../../models/chat.dart';
import '../../services/api_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

// Holds a selected file before upload
class _SelectedFile {
  final String name;
  final String mimeType;
  final Uint8List bytes;

  _SelectedFile({required this.name, required this.mimeType, required this.bytes});
}

class ChatConversationScreen extends StatefulWidget {
  const ChatConversationScreen({Key? key}) : super(key: key);

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _isLoading = false;
  bool _isUploading = false;
  List<ChatMessage> _messages = [];
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  String _conversationId = '';
  String _otherUserName = '';

  // Live updates: the initial fetch loads history, then a light poll (every 4s
  // while this screen is open) picks up new/deleted messages.
  Timer? _pollTimer;
  bool _pollingStarted = false;
  bool _isPolling = false;

  // Attachment states
  List<_SelectedFile> _selectedFiles = [];
  bool _isAttachmentMenuOpen = false;

  // Animation controller for the floating attachment menu
  late AnimationController _menuAnimController;
  late Animation<double> _menuScaleAnim;
  late Animation<double> _menuOpacityAnim;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _menuAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _menuScaleAnim = CurvedAnimation(parent: _menuAnimController, curve: Curves.easeOutBack);
    _menuOpacityAnim = CurvedAnimation(parent: _menuAnimController, curve: Curves.easeOut);

    // The send button's enabled/disabled look is derived from
    // _messageController.text in build() below, but a TextField doesn't
    // trigger a parent rebuild just because its controller's text changed —
    // without this listener the button only updates whenever some unrelated
    // setState happens to fire (e.g. a new message arriving), which is what
    // made it look "stuck" disabled after typing.
    _messageController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    _conversationId = args['conversation_id'];
    _otherUserName = args['other_user_name'];

    if (_messages.isEmpty) {
      _fetchMessages();
    }
    if (!_pollingStarted) {
      _pollingStarted = true;
      _startPolling();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    _menuAnimController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _pollTimer?.cancel();
      _pollTimer = null;
    } else if (state == AppLifecycleState.resumed) {
      _startPolling();
      if (_conversationId.isNotEmpty) {
        _pollMessages();
      }
    }
  }

  // --- Live updates (polling) ---
  // The API is a Cloudflare Worker with plain HTTP endpoints (no WebSocket), so
  // new messages are picked up by a light poll while this screen is open.

  void _startPolling() {
    _pollTimer?.cancel();
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) {
      _pollTimer = null;
      return;
    }
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      final current = WidgetsBinding.instance.lifecycleState;
      if (current == null || current == AppLifecycleState.resumed) {
        _pollMessages();
      }
    });
  }

  Future<void> _pollMessages() async {
    if (!mounted || _isPolling || _conversationId.isEmpty) return;
    _isPolling = true;
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final response = await apiService.get('/chat/messages/$_conversationId');
      if (!mounted || response.statusCode != 200) return;
      final List data = jsonDecode(response.body);
      final fetched = data.map((json) => ChatMessage.fromJson(json)).toList();

      final changed = fetched.length != _messages.length ||
          (fetched.isNotEmpty && _messages.isNotEmpty &&
              (fetched.last.id != _messages.last.id ||
                  fetched.where((m) => m.isDeleted).length != _messages.where((m) => m.isDeleted).length));
      if (!changed) return;

      final hadNewIncoming = fetched.length > _messages.length;
      setState(() => _messages = fetched);
      if (hadNewIncoming) {
        _scrollToBottom();
        final currentUserId = Provider.of<AuthProvider>(context, listen: false).user?.id ?? '';
        if (fetched.isNotEmpty && fetched.last.senderId != currentUserId) _markAsRead();
      }
    } catch (e) {
      debugPrint('Chat poll failed: $e');
    } finally {
      _isPolling = false;
    }
  }

  // --- Data Fetching ---

  Future<void> _fetchMessages({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);

    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final response = await apiService.get('/chat/messages/$_conversationId');
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        // The backend already returns messages oldest-first (ready for a
        // normal top-to-bottom chat list) — reversing again here put the
        // newest message at the top and the oldest at the bottom, backwards.
        final fetched = data.map((json) => ChatMessage.fromJson(json)).toList();
        if (mounted) {
          setState(() => _messages = fetched);
          if (!silent) _scrollToBottom();
        }
      }
    } catch (e) {
      debugPrint('Failed to load chat messages: $e');
    }

    if (!silent && mounted) setState(() => _isLoading = false);

    // Tell the backend we've seen this conversation — otherwise the unread
    // badge on the chat list (and the notification bell) keeps showing this
    // conversation as unread even after the user has viewed the messages.
    // Live messages arriving afterward are marked read individually in
    // _handleSocketMessage.
    _markAsRead();
  }

  Future<void> _markAsRead() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      await apiService.put('/chat/conversations/$_conversationId/read', {});
    } catch (e) {
      debugPrint('Failed to mark conversation as read: $e');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  // --- File Picking ---

  Future<void> _pickFiles({FileType type = FileType.any, List<String>? allowedExtensions}) async {
    _closeAttachmentMenu();

    try {
      final result = await FilePicker.platform.pickFiles(
        type: type,
        allowedExtensions: allowedExtensions,
        allowMultiple: true,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      const maxBytes = AppConstants.maxUploadBytes;
      final oversized = result.files.any((f) => f.size > maxBytes || ((f.bytes?.length ?? 0) > maxBytes));
      if (oversized && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).chatFilesLimitExceeded),
            backgroundColor: AppConstants.error,
          ),
        );
      }

      final newFiles = result.files
          .where((f) => f.bytes != null && f.size <= maxBytes && f.bytes!.length <= maxBytes)
          .map((f) => _SelectedFile(
                name: f.name,
                mimeType: _guessMime(f.name),
                bytes: f.bytes!,
              ))
          .toList();

      setState(() => _selectedFiles.addAll(newFiles));
    } catch (e) {
      debugPrint('File pick failed: $e');
      // The system picker throws on some devices instead of just returning
      // null, so without this the button would appear to silently do nothing.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).teacherHomeworkPickerFailed),
            backgroundColor: AppConstants.error,
          ),
        );
      }
    }
  }

  // Opens a received attachment (document/video/audio) in an external app —
  // requests a short-lived signed URL so external viewers don't leak user credentials.
  Future<void> _openAttachment(String url) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final launched = await apiService.launchAttachmentUrl(url);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).chatNoAppToOpen), backgroundColor: AppConstants.error),
        );
      }
    } catch (e) {
      debugPrint('Failed to open attachment: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).chatFailedOpenAttachment), backgroundColor: AppConstants.error),
        );
      }
    }
  }

  String _guessMime(String name) {
    final ext = name.split('.').last.toLowerCase();
    const imgExts = ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'];
    const vidExts = ['mp4', 'webm', 'ogg', 'mov'];
    const audExts = ['mp3', 'wav', 'm4a', 'aac', 'ogg'];
    if (imgExts.contains(ext)) return 'image/$ext';
    if (vidExts.contains(ext)) return 'video/$ext';
    if (audExts.contains(ext)) return 'audio/$ext';
    return 'application/octet-stream';
  }

  void _removeSelectedFile(int idx) {
    setState(() => _selectedFiles.removeAt(idx));
  }

  // --- Attachment Menu ---

  void _toggleAttachmentMenu() {
    setState(() => _isAttachmentMenuOpen = !_isAttachmentMenuOpen);
    if (_isAttachmentMenuOpen) {
      _menuAnimController.forward(from: 0);
    } else {
      _menuAnimController.reverse();
    }
  }

  void _closeAttachmentMenu() {
    if (_isAttachmentMenuOpen) {
      setState(() => _isAttachmentMenuOpen = false);
      _menuAnimController.reverse();
    }
  }

  // --- Deleting ---

  Future<void> _confirmDeleteMessage(String messageId) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.chatDeleteMessageTitle),
        content: Text(l10n.chatDeleteMessageConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.commonCancel)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.commonDelete, style: const TextStyle(color: AppConstants.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await apiService.delete('/chat/messages/$_conversationId/$messageId');
      if (res.statusCode != 200) throw Exception('Delete failed (${res.statusCode})');
      if (mounted) {
        setState(() {
          _messages = _messages
              .map((m) => m.id == messageId
                  ? ChatMessage(
                      id: m.id,
                      senderId: m.senderId,
                      content: l10n.chatMessageDeletedByDefault,
                      timestamp: m.timestamp,
                      attachments: const [],
                      isDeleted: true,
                    )
                  : m)
              .toList();
        });
      }
    } catch (e) {
      debugPrint('Failed to delete message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.chatFailedDeleteMessage), backgroundColor: AppConstants.error),
        );
      }
    }
  }

  // --- Sending ---

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty && _selectedFiles.isEmpty) return;
    final l10n = AppLocalizations.of(context);

    setState(() => _isUploading = true);
    final pendingText = content;
    _messageController.clear();

    final apiService = Provider.of<ApiService>(context, listen: false);
    final List<String> uploadedUrls = [];

    try {
      // Upload each file and collect URLs
      for (final sf in _selectedFiles) {
        final result = await apiService.uploadFile(sf.bytes, sf.name);
        final url = result['url']?.toString();
        if (url != null && url.isNotEmpty) {
          uploadedUrls.add(url);
        }
      }
    } catch (e) {
      debugPrint('Upload failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.teacherHomeworkAttachmentUploadFailed),
            backgroundColor: AppConstants.error,
          ),
        );
      }
      setState(() => _isUploading = false);
      return;
    }

    try {
      final res = await apiService.post('/chat/messages/$_conversationId', {
        'content': pendingText,
        'attachments': uploadedUrls,
      });
      if (res.statusCode == 201 || res.statusCode == 200) {
        final saved = ChatMessage.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
        if (mounted && !_messages.any((m) => m.id == saved.id)) {
          setState(() {
            _messages = [..._messages, saved];
            _selectedFiles.clear();
          });
          _scrollToBottom();
        }
      } else {
        throw Exception('Send failed (${res.statusCode}): ${res.body}');
      }
    } catch (e) {
      debugPrint('Failed to send message: $e');
      if (mounted) {
        // Give the text back so the user can retry without retyping.
        if (_messageController.text.isEmpty) _messageController.text = pendingText;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.chatFailedSendMessage), backgroundColor: AppConstants.error),
        );
      }
    }

    if (mounted) setState(() => _isUploading = false);
  }

  // --- Attachment Rendering ---

  String _resolveUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    final base = AppConstants.baseUrl.replaceAll('/api', '');
    return '$base$url';
  }

  bool _isImage(String url) {
    final ext = url.split('.').last.split('?').first.toLowerCase();
    return ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'].contains(ext);
  }

  bool _isAudio(String url) {
    final ext = url.split('.').last.split('?').first.toLowerCase();
    return ['mp3', 'wav', 'm4a', 'aac'].contains(ext);
  }

  bool _isVideo(String url) {
    final ext = url.split('.').last.split('?').first.toLowerCase();
    return ['mp4', 'webm', 'mov', 'mkv', 'avi'].contains(ext);
  }

  Widget _buildAttachmentPreview(String url, bool isMe) {
    final fullUrl = _resolveUrl(url);
    final fileName = url.split('/').last;
    final token = Provider.of<ApiService>(context, listen: false).token;
    final headers = (token != null && fullUrl.contains('/api/upload/file')) ? {'Authorization': 'Bearer $token'} : null;

    if (_isImage(url)) {
      return GestureDetector(
        onTap: () => _showImageViewer(fullUrl),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            fullUrl,
            headers: headers,
            height: 160,
            fit: BoxFit.cover,
            loadingBuilder: (ctx, child, progress) {
              if (progress == null) return child;
              return Container(
                height: 160,
                width: 200,
                decoration: BoxDecoration(
                  color: AppConstants.outlineVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Center(
                  child: CircularProgressIndicator(
                    color: AppConstants.primary,
                    strokeWidth: 2,
                  ),
                ),
              );
            },
            errorBuilder: (ctx, _, __) => Container(
              height: 80,
              width: 160,
              decoration: BoxDecoration(
                color: AppConstants.outlineVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        ),
      );
    }

    if (_isAudio(url)) {
      return GestureDetector(
        onTap: () => _openAttachment(url),
        child: _AudioPlayerTile(url: fullUrl, fileName: fileName, isMe: isMe),
      );
    }

    // Generic document / video tile — opens externally (video files fall
    // through to here too, since there's no in-app video player).
    return GestureDetector(
      onTap: () => _openAttachment(url),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isMe
              ? Colors.white.withOpacity(0.15)
              : AppConstants.outlineVariant.withOpacity(0.25),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_isVideo(url) ? Icons.play_circle_outline : Icons.description_outlined, size: 22, color: AppConstants.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isMe ? Colors.white : AppConstants.onSurface,
                    ),
                  ),
                  Text(
                    _isVideo(url) ? AppLocalizations.of(context).chatVideoTapToPlay : AppLocalizations.of(context).chatDocumentTapToOpen,
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: isMe ? Colors.white70 : AppConstants.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showImageViewer(String url) {
    final token = Provider.of<ApiService>(context, listen: false).token;
    final headers = (token != null && url.contains('/api/upload/file')) ? {'Authorization': 'Bearer $token'} : null;

    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.of(ctx).pop(),
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: InteractiveViewer(
              child: Image.network(url, headers: headers, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  // --- Build ---

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentUserId = Provider.of<AuthProvider>(context, listen: false).user?.id ?? '';

    return GestureDetector(
      onTap: _closeAttachmentMenu,
      child: Scaffold(
        backgroundColor: AppConstants.background,
        appBar: AppBar(
          backgroundColor: AppConstants.surfaceContainerLowest,
          elevation: 0.5,
          iconTheme: const IconThemeData(color: AppConstants.onSurface),
          title: Text(
            _otherUserName,
            style: GoogleFonts.inter(
              textStyle: const TextStyle(
                color: AppConstants.primary,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
          actions: const [LanguageToggle()],
        ),
        body: Stack(
          children: [
            Column(
          children: [
            // Messages List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
                  : _messages.isEmpty
                      ? Center(
                          child: Text(
                            l10n.chatSayHello(_otherUserName),
                            style: GoogleFonts.inter(color: AppConstants.onSurfaceVariant),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(AppConstants.spaceMd),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final msg = _messages[index];
                            final isMe = msg.senderId == currentUserId;
                            return _buildMessageBubble(msg, isMe);
                          },
                        ),
            ),

            // Selected Files Preview Tray
            if (_selectedFiles.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppConstants.surfaceContainerLowest,
                  border: const Border(
                    top: BorderSide(color: AppConstants.outlineVariant, width: 0.5),
                  ),
                ),
                child: SizedBox(
                  height: 68,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _selectedFiles.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (ctx, idx) {
                      final sf = _selectedFiles[idx];
                      final isImg = sf.mimeType.startsWith('image/');
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppConstants.outlineVariant.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppConstants.outlineVariant.withOpacity(0.4),
                                width: 0.8,
                              ),
                            ),
                            child: isImg
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.memory(
                                      sf.bytes,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.image, size: 28, color: AppConstants.primary),
                                    ),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        sf.mimeType.startsWith('audio/')
                                            ? Icons.audiotrack
                                            : Icons.description_outlined,
                                        size: 24,
                                        color: AppConstants.primary,
                                      ),
                                      const SizedBox(height: 2),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        child: Text(
                                          sf.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(
                                              fontSize: 7, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                          // Remove button
                          Positioned(
                            top: -5,
                            right: -5,
                            child: GestureDetector(
                              onTap: () => _removeSelectedFile(idx),
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: const BoxDecoration(
                                  color: AppConstants.error,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close, size: 11, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),

            // Input Bar
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              decoration: const BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                border: Border(top: BorderSide(color: AppConstants.outlineVariant, width: 0.5)),
              ),
              child: SafeArea(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Attachment toggle button + floating menu
                    _buildAttachmentButton(),
                    const SizedBox(width: 8),

                    // Text field
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        enabled: !_isUploading,
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
                        decoration: InputDecoration(
                          hintText: _isUploading ? l10n.teacherHomeworkUploading : l10n.chatTypeMessage,
                          hintStyle: GoogleFonts.inter(
                              color: AppConstants.onSurfaceVariant, fontSize: 13),
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24.0),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24.0),
                            borderSide: const BorderSide(color: AppConstants.outlineVariant),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24.0),
                            borderSide:
                                const BorderSide(color: AppConstants.primary, width: 1.5),
                          ),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Send button
                    CircleAvatar(
                      backgroundColor: (_messageController.text.trim().isEmpty &&
                              _selectedFiles.isEmpty &&
                              !_isUploading)
                          ? AppConstants.outline.withOpacity(0.35)
                          : AppConstants.primary,
                      child: _isUploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : IconButton(
                              icon: const Icon(Icons.send, color: Colors.white, size: 18.0),
                              onPressed: (_messageController.text.trim().isEmpty &&
                                      _selectedFiles.isEmpty)
                                  ? null
                                  : _sendMessage,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
            ),

            // Floating attachment menu — rendered as a top-level Stack overlay
            // (not nested inside the small attachment-button Stack) so its
            // hit-test region always matches exactly where it's painted, even
            // though it visually floats above the input bar.
            if (_isAttachmentMenuOpen)
              Positioned(
                left: AppConstants.spaceMd + 8,
                bottom: 78,
                child: ScaleTransition(
                  scale: _menuScaleAnim,
                  alignment: Alignment.bottomLeft,
                  child: FadeTransition(
                    opacity: _menuOpacityAnim,
                    child: Material(
                      color: AppConstants.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(20),
                      elevation: 8,
                      shadowColor: Colors.black26,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: AppConstants.outlineVariant.withOpacity(0.4), width: 0.8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _AttachOption(
                              icon: Icons.description_outlined,
                              label: l10n.teacherHomeworkDocument,
                              color: const Color(0xFF4F46E5), // indigo
                              onTap: () => _pickFiles(
                                type: FileType.custom,
                                allowedExtensions: [
                                  'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt'
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            _AttachOption(
                              icon: Icons.image_outlined,
                              label: l10n.teacherHomeworkGallery,
                              color: const Color(0xFF0D9488), // teal
                              onTap: () => _pickFiles(type: FileType.image),
                            ),
                            const SizedBox(width: 16),
                            _AttachOption(
                              icon: Icons.audiotrack_outlined,
                              label: l10n.chatAudio,
                              color: const Color(0xFFEA580C), // orange
                              onTap: () => _pickFiles(type: FileType.audio),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // --- Attachment Toggle Button (paperclip) ---
  Widget _buildAttachmentButton() {
    return GestureDetector(
      onTap: _toggleAttachmentMenu,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _isAttachmentMenuOpen
              ? AppConstants.primary
              : AppConstants.outlineVariant.withOpacity(0.25),
        ),
        child: Icon(
          _isAttachmentMenuOpen ? Icons.close : Icons.add,
          size: 20,
          color: _isAttachmentMenuOpen ? Colors.white : AppConstants.primary,
        ),
      ),
    );
  }

  // --- Message Bubble ---
  Widget _buildMessageBubble(ChatMessage msg, bool isMe) {
    final deleted = msg.isDeleted;
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            // Bubble itself
            GestureDetector(
              onLongPress: (isMe && !deleted) ? () => _confirmDeleteMessage(msg.id) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                decoration: BoxDecoration(
                  color: deleted
                      ? AppConstants.surfaceContainerLowest
                      : (isMe ? AppConstants.primary : AppConstants.surfaceContainerLowest),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16.0),
                    topRight: const Radius.circular(16.0),
                    bottomLeft: Radius.circular(isMe ? 16.0 : 0.0),
                    bottomRight: Radius.circular(isMe ? 0.0 : 16.0),
                  ),
                  border: deleted
                      ? Border.all(color: AppConstants.outlineVariant.withOpacity(0.6), width: 1)
                      : (isMe
                          ? null
                          : Border.all(
                              color: AppConstants.outlineVariant.withOpacity(0.3), width: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Attachments
                    if (!deleted && msg.attachments.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...msg.attachments.map(
                            (url) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: _buildAttachmentPreview(url, isMe),
                            ),
                          ),
                        ],
                      ),

                    // Text content
                    if (msg.content.isNotEmpty || deleted)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (deleted)
                            Padding(
                              padding: const EdgeInsets.only(right: 5),
                              child: Icon(Icons.block,
                                  size: 13, color: AppConstants.onSurfaceVariant.withOpacity(0.7)),
                            ),
                          Flexible(
                            child: Text(
                              (deleted && msg.content.isEmpty) ? AppLocalizations.of(context).chatMessageDeletedByDefault : msg.content,
                              style: GoogleFonts.inter(
                                textStyle: TextStyle(
                                  fontSize: 13,
                                  fontStyle: deleted ? FontStyle.italic : FontStyle.normal,
                                  color: deleted
                                      ? AppConstants.onSurfaceVariant.withOpacity(0.7)
                                      : (isMe ? Colors.white : AppConstants.onSurface),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Attachment Option Widget ---
class _AttachOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _AttachOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: color,
            shape: const CircleBorder(),
            elevation: 3,
            shadowColor: color.withOpacity(0.4),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 46,
                height: 46,
                child: Icon(icon, color: Colors.white, size: 22),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: AppConstants.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// --- Simple Audio Player Tile (no external packages) ---
class _AudioPlayerTile extends StatelessWidget {
  final String url;
  final String fileName;
  final bool isMe;

  const _AudioPlayerTile({
    required this.url,
    required this.fileName,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isMe
            ? Colors.white.withOpacity(0.15)
            : AppConstants.outlineVariant.withOpacity(0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.audiotrack,
            size: 22,
            color: isMe ? Colors.white : AppConstants.primary,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isMe ? Colors.white : AppConstants.onSurface,
                  ),
                ),
                Text(
                  AppLocalizations.of(context).chatAudioTapToPlay,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: isMe ? Colors.white70 : AppConstants.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
