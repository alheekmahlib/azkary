import 'package:get/get.dart';

import 'feature_strings.dart';

/// GetX Translations map for the app.
///
/// Keys were originally sourced from the project's ARB files (now removed)
/// and transcribed verbatim into this Dart class.
///
/// Locale codes match the two-char language codes used by
/// `AzkaryController.changeLocale('ar' | 'en' | 'es')` and `Get.updateLocale`.
///
/// The single placeholder key `importSuccess` ("{count} favorites imported")
/// is consumed via `.trParams({'count': value.toString()})` at call sites.
class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
        for (final MapEntry(key: lang, value: strings) in _legacy.entries)
          lang: {...strings, ...featureStrings[lang]!},
      };

  static const Map<String, Map<String, String>> _legacy = {
        'ar': {
          'feedback_subtitle': 'شاركنا ملاحظاتك أو أبلغ عن مشكلة',
          'feedback_message_hint': 'اكتب رسالتك هنا...',
          'feedback_contact_optional': 'بريدك للتواصل (اختياري)',
          'feedback_sent_success': 'تم إرسال ملاحظتك بنجاح!',
          'feedback_sent_error': 'تعذّر إرسال الملاحظة. حاول مرة أخرى.',
          'no_feedback_yet': 'لم ترسل أي ملاحظة بعد',
          'feedback_reply_hint': 'اكتب متابعة...',
          'feedback_reply_title': 'ردّ المشرف',
          'feedback_status_planned': 'مُخطّط',
          'feedback_status_in_progress': 'قيد التنفيذ',
          'feedback_status_complete': 'مكتمل',
          'feedback_admin_role': 'المشرف',
          'feedback_you_role': 'أنا',
          'characters_remaining': 'حرف متبقٍ',
          'feedback_pick_images': 'صور',
          'feedback_pick_video': 'فيديو',
          'feedback_max_files': 'الحد الأقصى 5 ملفات',
          'feedback_file_too_large': 'حجم الملف كبير جداً',
          'feedback_invalid_type': 'نوع الملف غير مدعوم',
          'feedback_uploading': 'جارٍ الرفع...',
        },
        'en': {
          'feedback_subtitle': 'Share your feedback or report an issue',
          'feedback_message_hint': 'Write your message here...',
          'feedback_contact_optional': 'Contact email (optional)',
          'feedback_sent_success': 'Your feedback was sent successfully!',
          'feedback_sent_error': 'Could not send feedback. Please try again.',
          'no_feedback_yet': "You haven't sent any feedback yet",
          'feedback_reply_hint': 'Write a follow-up...',
          'feedback_reply_title': 'Admin Reply',
          'feedback_status_planned': 'Planned',
          'feedback_status_in_progress': 'In Progress',
          'feedback_status_complete': 'Complete',
          'feedback_admin_role': 'Admin',
          'feedback_you_role': 'Me',
          'characters_remaining': 'characters remaining',
          'feedback_pick_images': 'Photos',
          'feedback_pick_video': 'Video',
          'feedback_max_files': 'Maximum 5 files',
          'feedback_file_too_large': 'File size is too large',
          'feedback_invalid_type': 'Unsupported file type',
          'feedback_uploading': 'Uploading...',
        },
        'es': {
          'feedback_subtitle': 'Comparte tus comentarios o reporta un problema',
          'feedback_message_hint': 'Escribe tu mensaje aquí...',
          'feedback_contact_optional': 'Correo de contacto (opcional)',
          'feedback_sent_success': '¡Tu comentario se envió con éxito!',
          'feedback_sent_error':
              'No se pudo enviar el comentario. Inténtalo de nuevo.',
          'no_feedback_yet': 'Aún no has enviado ningún comentario',
          'feedback_reply_hint': 'Escribe un seguimiento...',
          'feedback_reply_title': 'Respuesta del admin',
          'feedback_status_planned': 'Planificado',
          'feedback_status_in_progress': 'En progreso',
          'feedback_status_complete': 'Completado',
          'feedback_admin_role': 'Admin',
          'feedback_you_role': 'Yo',
          'characters_remaining': 'caracteres restantes',
          'feedback_pick_images': 'Fotos',
          'feedback_pick_video': 'Video',
          'feedback_max_files': 'Máximo 5 archivos',
          'feedback_file_too_large': 'El archivo es demasiado grande',
          'feedback_invalid_type': 'Tipo de archivo no admitido',
          'feedback_uploading': 'Subiendo...',
        },
      };
}
