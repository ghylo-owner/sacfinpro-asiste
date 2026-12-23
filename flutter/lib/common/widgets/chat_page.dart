import 'package:dash_chat_2/dash_chat_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/models/chat_model.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import '../../mobile/pages/home_page.dart';
import '../../asiste/asiste_chat_estilo.dart';

enum ChatPageType {
  mobileMain,
  desktopCM,
}

class ChatPage extends StatelessWidget implements PageShape {
  late final ChatModel chatModel;
  final ChatPageType? type;

  ChatPage({ChatModel? chatModel, this.type}) {
    this.chatModel = chatModel ?? gFFI.chatModel;
  }

  @override
  final title = translate("Chat");

  @override
  final icon = unreadTopRightBuilder(gFFI.chatModel.mobileUnreadSum);

  @override
  final appBarActions = [
    PopupMenuButton<MessageKey>(
        tooltip: "",
        icon: unreadTopRightBuilder(gFFI.chatModel.mobileUnreadSum,
            icon: Icon(Icons.group)),
        itemBuilder: (context) {
          // only mobile need [appBarActions], just bind gFFI.chatModel
          final chatModel = gFFI.chatModel;
          return chatModel.messages.entries.map((entry) {
            final key = entry.key;
            final user = entry.value.chatUser;
            final client = gFFI.serverModel.clients
                .firstWhereOrNull((e) => e.id == key.connId);
            final connected =
                gFFI.serverModel.clients.any((e) => e.id == key.connId);
            return PopupMenuItem<MessageKey>(
              child: Row(
                children: [
                  Icon(
                          key.isOut
                              ? Icons.call_made_rounded
                              : Icons.call_received_rounded,
                          color: MyTheme.accent)
                      .marginOnly(right: 6),
                  Text("${user.firstName}   ${user.id}"),
                  if (connected)
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color.fromARGB(255, 46, 205, 139)),
                    ).marginSymmetric(horizontal: 2),
                  if (client != null)
                    unreadMessageCountBuilder(client.unreadChatMessageCount)
                        .marginOnly(left: 4)
                ],
              ),
              value: key,
            );
          }).toList();
        },
        onSelected: (key) {
          gFFI.chatModel.changeCurrentKey(key);
        })
  ];

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: chatModel,
      child: Container(
        decoration: asisteChatFondo(),
        child: Consumer<ChatModel>(
          builder: (context, chatModel, child) {
            final readOnly = type == ChatPageType.mobileMain &&
                    (chatModel.currentKey.connId == ChatModel.clientModeID ||
                        gFFI.serverModel.clients.every((e) =>
                            e.id != chatModel.currentKey.connId ||
                            chatModel.currentUser == null)) ||
                type == ChatPageType.desktopCM &&
                    gFFI.serverModel.clients
                            .firstWhereOrNull(
                                (e) => e.id == chatModel.currentKey.connId)
                            ?.disconnected ==
                        true;
            // El técnico conversa siempre con clientModeID; en el equipo del cliente es otra conexión.
            final soySoporte =
                chatModel.currentKey.connId == ChatModel.clientModeID;
            bool propio(ChatMessage m) => m.user.id == chatModel.me.id;
            final sinMensajes = (chatModel
                        .messages[chatModel.currentKey]?.chatMessages ??
                    [])
                .isEmpty;
            return Column(children: [
              if (type == ChatPageType.desktopCM)
                const AsisteChatCabecera(titulo: 'Chat con el técnico'),
              Expanded(
                  child: Stack(
              children: [
                if (sinMensajes && !readOnly) const AsisteChatVacio(),
                LayoutBuilder(builder: (context, constraints) {
                  final chat = DashChat(
                    onSend: chatModel.send,
                    currentUser: chatModel.me,
                    messages: chatModel
                            .messages[chatModel.currentKey]?.chatMessages ??
                        [],
                    readOnly: readOnly,
                    inputOptions: InputOptions(
                      focusNode: chatModel.inputNode,
                      textController: chatModel.textController,
                      inputTextStyle: const TextStyle(
                          fontSize: 14, color: Color(0xFF0F1C2E)),
                      inputDecoration:
                          asisteChatEntrada(translate('Write a message')),
                      inputToolbarStyle: asisteChatBarraEntrada(),
                      alwaysShowSend: true,
                      inputToolbarPadding:
                          const EdgeInsets.fromLTRB(10, 8, 10, 8),
                      sendButtonBuilder: (send) => AsisteBotonEnviar(
                          alEnviar: chatModel.isConnManager
                              ? () => chatModel.checkSend(send)
                              : send),
                    ),
                    messageOptions: MessageOptions(
                      showOtherUsersAvatar: false,
                      showOtherUsersName: false,
                      textColor: const Color(0xFF1E293B),
                      maxWidth: constraints.maxWidth * 0.7,
                      messagePadding:
                          const EdgeInsets.fromLTRB(13, 9, 13, 7),
                      messageTextBuilder: (message, _, __) =>
                          AsisteTextoMensaje(
                              texto: message.text,
                              hora: message.createdAt,
                              propio: propio(message)),
                      messageDecorationBuilder:
                          (message, previousMessage, nextMessage) =>
                              asisteBurbuja(
                                  soporte: propio(message) == soySoporte,
                                  propio: propio(message)),
                    ),
                  ).workaroundFreezeLinuxMint();
                  return SelectionArea(child: chat);
                }),
              ],
                  )),
            ]);
          },
        ),
      ),
    );
  }
}
