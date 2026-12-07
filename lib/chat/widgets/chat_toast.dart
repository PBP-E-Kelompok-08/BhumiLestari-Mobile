import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';

/// Menampilkan pemberitahuan toast bergaya BhumiLestari (sukses atau gagal).
void showChatToast(
  BuildContext context, {
  required String message,
  bool isError = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        duration: const Duration(seconds: 3),
        content: Center(
          child: ChatToastCard(
            message: message,
            isError: isError,
          ),
        ),
      ),
    );
}

/// Alias agar pemanggil lama `showBuyerChatToast` tetap kompatibel.
void showBuyerChatToast(
  BuildContext context, {
  required String message,
  bool isError = false,
}) => showChatToast(context, message: message, isError: isError);

/// Kartu toast putih dengan garis tepi kiri hijau (sukses) atau merah (gagal).
class ChatToastCard extends StatelessWidget {
  const ChatToastCard({
    super.key,
    required this.message,
    this.isError = false,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final stripeColor =
        isError ? ChatPalette.errorRed : ChatPalette.darkSage;

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 240, maxWidth: 340),
      child: Material(
        color: Colors.white,
        elevation: 4,
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 9, color: stripeColor),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 15,
                  ),
                  child: Text(
                    message,
                    style: GoogleFonts.prompt(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: ChatPalette.forestText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alias agar pemanggil lama `BuyerChatToastCard` tetap kompatibel.
typedef BuyerChatToastCard = ChatToastCard;
