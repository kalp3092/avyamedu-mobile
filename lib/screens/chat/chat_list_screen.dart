import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../models/chat.dart';
import '../../services/api_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/language_toggle.dart';
import '../../l10n/generated/app_localizations.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({Key? key}) : super(key: key);

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  String _roleLabel(AppLocalizations l10n, String role) {
    switch (role) {
      case 'superadmin':
        return l10n.settingsRoleSuperadmin;
      case 'admin':
        return l10n.settingsRoleAdmin;
      case 'teacher':
        return l10n.settingsRoleTeacher;
      case 'student':
        return l10n.settingsRoleStudent;
      default:
        return role;
    }
  }

  bool _isLoading = false;
  List<Conversation> _conversations = [];
  List<Contact> _contacts = [];
  bool _contactsLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchConversations();
  }

  Future<void> _fetchConversations({bool forceRefresh = false}) async {
    if (forceRefresh || _conversations.isEmpty) {
      setState(() {
        _isLoading = true;
      });
    }

    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final response = await apiService.getCached(
        '/chat/conversations',
        freshFor: const Duration(seconds: 45),
        forceRefresh: forceRefresh,
        onCacheHit: (cached) {
          if (mounted && cached is List) {
            setState(() {
              _conversations = cached.map((json) => Conversation.fromJson(json)).toList();
              _isLoading = false;
            });
          }
        },
      );
      if (response.statusCode == 200 && mounted) {
        final List data = jsonDecode(response.body);
        setState(() {
          _conversations = data.map((json) => Conversation.fromJson(json)).toList();
        });
      }
    } catch (e) {
      print('Failed to load conversations: $e');
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Mirrors the web app's "New Chat" flow: fetch eligible contacts (teachers
  // for students, students/admins for teachers), let the user search & pick
  // one, then open (or create) the conversation with them.
  Future<void> _openNewChatModal() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _contactsLoading = true;
    });

    final apiService = Provider.of<ApiService>(context, listen: false);
    try {
      final response = await apiService.getCached(
        '/chat/contacts',
        freshFor: const Duration(minutes: 2),
      );
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        _contacts = data.map((json) => Contact.fromJson(json)).toList();
      }
    } catch (e) {
      print('Failed to load contacts: $e');
    }

    if (!mounted) return;
    setState(() {
      _contactsLoading = false;
    });

    final currentUserId = Provider.of<AuthProvider>(context, listen: false).user?.id ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        String search = '';
        return StatefulBuilder(
          builder: (sheetContext, setModalState) {
            final filtered = _contacts
                .where((c) => c.fullName.toLowerCase().contains(search.toLowerCase()))
                .toList();

            return Container(
              height: MediaQuery.of(sheetContext).size.height * 0.75,
              decoration: const BoxDecoration(
                color: AppConstants.surfaceContainerLowest,
                borderRadius: BorderRadius.vertical(top: Radius.circular(AppConstants.radiusXl)),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        AppConstants.spaceMd, AppConstants.spaceMd, AppConstants.spaceSm, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.chatListStartNewChat,
                          style: GoogleFonts.inter(
                            textStyle: const TextStyle(
                              color: AppConstants.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: AppConstants.onSurfaceVariant),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd),
                    child: TextField(
                      autofocus: false,
                      onChanged: (value) => setModalState(() => search = value),
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
                      decoration: InputDecoration(
                        hintText: l10n.chatListSearchContacts,
                        prefixIcon: const Icon(Icons.search, size: 20, color: AppConstants.outline),
                        contentPadding: const EdgeInsets.symmetric(vertical: 10.0),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                          borderSide: const BorderSide(color: AppConstants.outlineVariant),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                          borderSide: const BorderSide(color: AppConstants.primary),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  Expanded(
                    child: _contactsLoading
                        ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
                        : filtered.isEmpty
                            ? Center(
                                child: Text(
                                  l10n.chatListNoMatchingContacts,
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                    color: AppConstants.onSurfaceVariant,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final contact = filtered[index];
                                  final subtitle = contact.role == 'teacher'
                                      ? l10n.adminUsersFacultyFallback
                                      : contact.grade != null
                                          ? l10n.studyMaterialClassLabel('${contact.grade}-${contact.section}')
                                          : _roleLabel(l10n, contact.role).toUpperCase();

                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: CircleAvatar(
                                      backgroundColor: AppConstants.primary.withOpacity(0.08),
                                      backgroundImage:
                                          contact.avatar != null ? NetworkImage(contact.avatar!) : null,
                                      child: contact.avatar == null
                                          ? Text(
                                              contact.fullName.isNotEmpty
                                                  ? contact.fullName[0].toUpperCase()
                                                  : '?',
                                              style: const TextStyle(
                                                color: AppConstants.primary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            )
                                          : null,
                                    ),
                                    title: Text(
                                      contact.fullName,
                                      style: GoogleFonts.inter(
                                        textStyle: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: AppConstants.onSurface,
                                        ),
                                      ),
                                    ),
                                    subtitle: Text(
                                      subtitle,
                                      style: GoogleFonts.inter(
                                        textStyle: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppConstants.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    trailing: const Icon(Icons.chevron_right, color: AppConstants.outline),
                                    onTap: () {
                                      Navigator.pop(sheetContext);
                                      final ids = [currentUserId, contact.userId]..sort();
                                      final conversationId = '${ids[0]}__${ids[1]}';
                                      Navigator.pushNamed(
                                        context,
                                        '/chat/conversation',
                                        arguments: {
                                          'conversation_id': conversationId,
                                          'other_user_name': contact.fullName,
                                        },
                                      ).then((_) => _fetchConversations(forceRefresh: true));
                                    },
                                  );
                                },
                              ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: const RoleBottomNav(active: NavTab.chat),
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surfaceContainerLowest,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppConstants.onSurface),
        title: Text(
          l10n.chatListMessagesTitle,
          style: GoogleFonts.inter(
            textStyle: const TextStyle(
              color: AppConstants.primary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppConstants.primary),
            onPressed: () => _fetchConversations(forceRefresh: true),
          ),
          const LanguageToggle(),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppConstants.primary))
          : _conversations.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.chat_bubble_outline, size: 48, color: AppConstants.outline),
                      const SizedBox(height: AppConstants.spaceSm),
                      Text(
                        l10n.chatListNoActiveConversations,
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppConstants.onSurfaceVariant),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        l10n.chatListTapNewChatHint,
                        style: GoogleFonts.inter(fontSize: 12, color: AppConstants.outline),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  itemCount: _conversations.length,
                  itemBuilder: (context, index) {
                    final conv = _conversations[index];

                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.0),
                        side: const BorderSide(color: AppConstants.outlineVariant, width: 0.5),
                      ),
                      color: AppConstants.surfaceContainerLowest,
                      child: ListTile(
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            '/chat/conversation',
                            arguments: {
                              'conversation_id': conv.conversationId,
                              'other_user_name': conv.otherUserName,
                            },
                          ).then((_) => _fetchConversations(forceRefresh: true));
                        },
                        contentPadding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceMd, vertical: AppConstants.spaceSm),
                        leading: CircleAvatar(
                          backgroundColor: AppConstants.primary.withOpacity(0.05),
                          child: Text(
                            conv.otherUserName[0].toUpperCase(),
                            style: const TextStyle(
                              color: AppConstants.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                conv.otherUserName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppConstants.onSurface,
                                  ),
                                ),
                              ),
                            ),
                            if (conv.unreadCount > 0)
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppConstants.error,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${conv.unreadCount}',
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            conv.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              textStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: conv.unreadCount > 0 ? FontWeight.bold : FontWeight.normal,
                                color: conv.unreadCount > 0 ? AppConstants.onSurface : AppConstants.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewChatModal,
        backgroundColor: AppConstants.primary,
        icon: const Icon(Icons.add_comment, color: Colors.white),
        label: Text(
          l10n.chatListNewChat,
          style: GoogleFonts.inter(
            textStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
      ),
    );
  }
}
