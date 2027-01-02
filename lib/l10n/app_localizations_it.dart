// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get errorUnexpected => 'Qualcosa è andato storto. Riprova.';

  @override
  String get errorInvalidFile =>
      'Questo file non è un\'esportazione di Laternote o è danneggiato. Non è stato importato nulla.';

  @override
  String get errorLinkOpen => 'Impossibile aprire il link.';

  @override
  String get errorImage =>
      'Impossibile usare questa immagine. Provane un\'altra.';

  @override
  String get errorMicrophoneDenied =>
      'Per registrare un messaggio vocale, consenti il microfono a Laternote nelle impostazioni del dispositivo.';

  @override
  String get errorRecording =>
      'Impossibile registrare il messaggio vocale. Riprova.';

  @override
  String get errorPlayback => 'Impossibile riprodurre il messaggio vocale.';

  @override
  String get errorBackupFolderMissing =>
      'La cartella di backup non si trova. Sceglila di nuovo.';

  @override
  String get errorBackupPermissionLost =>
      'Laternote non può più scrivere nella cartella di backup. Sceglila di nuovo.';

  @override
  String get errorBackupNoSpace =>
      'Non c\'è abbastanza spazio per il backup. Il backup precedente non è cambiato.';

  @override
  String get errorBackupUnsupportedFolder =>
      'Questa cartella non può contenere backup. Scegline un\'altra.';

  @override
  String get errorBackupFailed =>
      'Impossibile scrivere il backup. Il backup precedente non è cambiato.';

  @override
  String get validationBodyEmpty => 'Scrivi qualcosa al te del futuro.';

  @override
  String validationBodyTooLong(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Resta sotto i $maxString caratteri.';
  }

  @override
  String validationPlaceTooLong(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Resta sotto i $maxString caratteri per il luogo.';
  }

  @override
  String get validationOpenWhenEmpty => 'Scrivi quando aprirla.';

  @override
  String validationOpenWhenTooLong(int max) {
    return 'Resta sotto i $max caratteri.';
  }

  @override
  String get validationDeliveryMissing =>
      'Scegli una data e un\'ora di consegna.';

  @override
  String get validationDeliveryInPast => 'Scegli un orario nel futuro.';

  @override
  String get validationAlreadyOpening =>
      'Questo messaggio si sta già aprendo, quindi non può essere eliminato.';

  @override
  String get validationNotOpenedYet =>
      'Leggi questa lettera almeno una volta prima di eliminarla.';

  @override
  String get commonRetry => 'Riprova';

  @override
  String get commonCancel => 'Annulla';

  @override
  String get commonDelete => 'Elimina';

  @override
  String get homeSettingsTooltip => 'Impostazioni';

  @override
  String get homeInboxTab => 'Arrivate';

  @override
  String get homeSealedTab => 'Sigillate';

  @override
  String get quickActionSealLetter => 'Sigilla una lettera';

  @override
  String get quickActionSealedLetters => 'Lettere sigillate';

  @override
  String get homeNewMessage => 'Nuovo messaggio';

  @override
  String get homeStartHere => 'Inizia qui';

  @override
  String homeNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuove',
      one: '1 nuova',
    );
    return '$_temp0';
  }

  @override
  String homeSealedCount(int count) {
    return '$count in attesa';
  }

  @override
  String get inboxLoading => 'Caricamento delle lettere arrivate…';

  @override
  String get inboxEmpty =>
      'Non si è ancora aperto nulla. I tuoi messaggi arrivano qui quando è il loro momento.';

  @override
  String get inboxNewHeader => 'Nuovi';

  @override
  String get inboxForYou => 'Una lettera per te';

  @override
  String get inboxTapToOpen => 'Tocca la busta per aprirla';

  @override
  String get inboxReadHeader => 'Letti';

  @override
  String inboxArrived(String date) {
    return 'Arrivato il $date';
  }

  @override
  String inboxOpened(String date) {
    return 'Aperto il $date';
  }

  @override
  String inboxWrittenOn(String date) {
    return 'Scritto il $date';
  }

  @override
  String inboxGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lettere',
      one: '1 lettera',
    );
    return '$_temp0';
  }

  @override
  String get inboxNoPlace => 'Nessun luogo';

  @override
  String get inboxGroupingLabel => 'Raggruppa le lettere lette';

  @override
  String get inboxGroupingYearWritten => 'Per anno di scrittura';

  @override
  String get inboxGroupingYearOpened => 'Per anno di apertura';

  @override
  String get inboxGroupingPlace => 'Per luogo';

  @override
  String get inboxWithPhoto => 'con una foto';

  @override
  String get inboxWithVoice => 'con un messaggio vocale';

  @override
  String get inboxCapsule => 'Capsula';

  @override
  String get inboxReadAgain => 'Rileggi';

  @override
  String get sealedLoading =>
      'Caricamento dei messaggi sigillati… Intanto puoi iniziarne uno nuovo.';

  @override
  String get sealedEmpty =>
      'Ancora nessun messaggio sigillato. Tocca il foglio qui sotto per scrivere al te del futuro.';

  @override
  String get sealedOpeningSoon => 'Si apre a breve';

  @override
  String get sealedNext => 'La prossima ad aprirsi';

  @override
  String get sealedToday => 'oggi';

  @override
  String get sealedWhenever => 'Da aprire quando vuoi';

  @override
  String get sealedOpens => 'Si apre';

  @override
  String sealedOpensAt(String time) {
    return 'alle $time';
  }

  @override
  String get sealedOpensWhenChosen => 'quando vuoi tu';

  @override
  String get sealedOpenContent =>
      'Passerà in Arrivate. L\'operazione non può essere annullata.';

  @override
  String get sealedOpenNow => 'Apri ora';

  @override
  String messagePlace(String place) {
    return 'Luogo: $place';
  }

  @override
  String get sealedOn => 'Sigillato il';

  @override
  String get sealedWrittenBy => 'Scritto da';

  @override
  String get sealedWrittenOn => 'Scritto il';

  @override
  String sealedDateRange(String first, String last) {
    return '$first – $last';
  }

  @override
  String sealedCountdown(String duration) {
    return 'tra $duration';
  }

  @override
  String countdownYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anni',
      one: '1 anno',
    );
    return '$_temp0';
  }

  @override
  String countdownMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mesi',
      one: '1 mese',
    );
    return '$_temp0';
  }

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni',
      one: '1 giorno',
    );
    return '$_temp0';
  }

  @override
  String countdownHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ore',
      one: '1 ora',
    );
    return '$_temp0';
  }

  @override
  String countdownMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuti',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get countdownUnderMinute => 'meno di un minuto';

  @override
  String get sealedDeleted => 'Messaggio eliminato.';

  @override
  String get sealedDeleteTitle => 'Eliminare questo messaggio sigillato?';

  @override
  String get sealedDeleteContent =>
      'Non si aprirà mai. L\'operazione non può essere annullata.';

  @override
  String get messageTitle => 'Messaggio';

  @override
  String get messageOpeningEnvelope =>
      'Apertura della busta. Tocca per saltare.';

  @override
  String get letterImageLabel => 'Immagine allegata alla lettera';

  @override
  String get messageUnavailable =>
      'Questo messaggio non è disponibile. Forse non si è ancora aperto, oppure è stato eliminato.';

  @override
  String get messageOpening => 'Apertura del messaggio…';

  @override
  String get messageDeleteTitle => 'Eliminare questa lettera?';

  @override
  String get messageDeleteContent =>
      'Verrà eliminata per sempre da questo dispositivo, con tutto ciò che contiene. L\'operazione non può essere annullata. Le copie nei file che hai esportato o nei backup del dispositivo restano come sono.';

  @override
  String get replyAction => 'Rispondi al te del passato';

  @override
  String get replyHint => 'Ciao, passato me,';

  @override
  String get replyFinalNote =>
      'Una volta salvata, la risposta non si può modificare, solo eliminare.';

  @override
  String get replySave => 'Salva risposta';

  @override
  String replyLater(String duration) {
    return 'Risposta scritta $duration dopo';
  }

  @override
  String replyWrittenOn(String date) {
    return 'Scritta il $date';
  }

  @override
  String get replyDelete => 'Elimina risposta';

  @override
  String get replyDeleteTitle => 'Eliminare questa risposta?';

  @override
  String get replyDeleteContent =>
      'La lettera resta. L\'operazione non può essere annullata.';

  @override
  String get replyDeleted => 'Risposta eliminata.';

  @override
  String get replyDiscardTitle => 'Scartare la risposta?';

  @override
  String get replyDiscardContent => 'Non è stata salvata.';

  @override
  String get messageDeleted => 'Lettera eliminata.';

  @override
  String messageWrittenOn(String date) {
    return 'Scritto il $date';
  }

  @override
  String messageSetToOpen(String delivery) {
    return 'Da aprire $delivery';
  }

  @override
  String messageOpenedWhenChosen(String delivery) {
    return 'Aperta $delivery';
  }

  @override
  String deliveryDateTime(String date, String time) {
    return '$date alle $time';
  }

  @override
  String get composeTitle => 'Nuovo messaggio';

  @override
  String get composeDiscardTooltip => 'Elimina bozza';

  @override
  String get composeDiscardTitle => 'Eliminare la bozza?';

  @override
  String get composeDiscardContent => 'Verrà cancellata da questo dispositivo.';

  @override
  String get composeKeep => 'Tieni';

  @override
  String get composeDiscard => 'Elimina';

  @override
  String get composeBodyHint => 'Ciao, futuro me,';

  @override
  String get composeDeliverOn => 'Consegna il';

  @override
  String get composeOpensOnDate => 'In una data';

  @override
  String get composeOpensWhenChosen => 'Quando voglio';

  @override
  String get composeOpenWhenHint => 'Apri quando…';

  @override
  String get composePickDateTime => 'Scegli data e ora';

  @override
  String get composeSeal => 'Sigilla…';

  @override
  String get composePlaceHint => 'Da dove stai scrivendo?';

  @override
  String get composeVoice => 'Voce';

  @override
  String get composePhoto => 'Foto';

  @override
  String get composePlace => 'Luogo';

  @override
  String get composeAddImage => 'Aggiungi un\'immagine';

  @override
  String get composeAddingImage => 'Aggiunta dell\'immagine…';

  @override
  String get composeAddPlace => 'Aggiungi un luogo';

  @override
  String get composeShowVoice => 'Mostra il messaggio vocale';

  @override
  String get composeShowImage => 'Mostra l\'immagine';

  @override
  String get composeShowPlace => 'Mostra il luogo';

  @override
  String get composeInLetter => 'nella lettera';

  @override
  String get composeRemoveImage => 'Rimuovi immagine';

  @override
  String get voiceTitle => 'Messaggio vocale';

  @override
  String get voicePlay => 'Riproduci messaggio vocale';

  @override
  String get voicePause => 'Metti in pausa il messaggio vocale';

  @override
  String voiceProgress(String position, String duration) {
    return '$position / $duration';
  }

  @override
  String get voiceSeek => 'Posizione di riproduzione';

  @override
  String voicePosition(String position, String duration) {
    return '$position di $duration';
  }

  @override
  String get voiceRecord => 'Registra un messaggio vocale';

  @override
  String get voiceListening => 'Sto ascoltando';

  @override
  String voiceTimeLeft(String time) {
    return '$time di filo rimasto';
  }

  @override
  String voiceTimeUsed(String time) {
    return '$time registrati';
  }

  @override
  String get voiceCut => 'Taglia';

  @override
  String get voiceCutLabel => 'Taglia: ferma e conserva la registrazione';

  @override
  String get voiceRecordAgain => 'Registra di nuovo';

  @override
  String get voiceRemove => 'Rimuovi registrazione';

  @override
  String get microphoneExplainTitle => 'Registra la tua voce';

  @override
  String get microphoneExplainBody =>
      'Laternote ha bisogno del microfono per registrare un messaggio vocale per la tua lettera. Ascolta solo mentre registri, e la registrazione resta su questo dispositivo.';

  @override
  String get microphoneExplainContinue => 'Continua';

  @override
  String get microphoneDeniedTitle => 'Il microfono è disattivato';

  @override
  String get microphoneOpenSettings => 'Apri impostazioni';

  @override
  String get composeSaveFailed =>
      'Non salvata su questo dispositivo. Tieni aperta l\'app o riprova.';

  @override
  String get composeSavedLocally =>
      'La bozza è salvata solo su questo dispositivo.';

  @override
  String get openingDateTitle => 'Quando si apre?';

  @override
  String get openingDateTape => 'Metro da sarta per la data di apertura';

  @override
  String get openingDateTapeHint =>
      'Tira il metro: ogni segno grande è un mese';

  @override
  String get openingDateToday => 'Oggi';

  @override
  String get openingDateDayBefore => '−1 giorno';

  @override
  String get openingDateDayAfter => '+1 giorno';

  @override
  String get openingDateExact => 'Scegli la data';

  @override
  String get openingDateDay => 'Data';

  @override
  String get openingDateMorning => 'Mattina';

  @override
  String get openingDateAfternoon => 'Pomeriggio';

  @override
  String get openingDateEvening => 'Sera';

  @override
  String get openingDateTime => 'Ora';

  @override
  String get openingDateDone => 'Fatto';

  @override
  String get reviewTitle => 'Rivedi';

  @override
  String get reviewSealing => 'Sigillatura del messaggio';

  @override
  String get sewToSeal => 'Fai scorrere l\'ago per chiudere';

  @override
  String get reviewSealedHint =>
      'Una volta sigillato, non potrai leggerlo finché non si apre.';

  @override
  String get reviewOpens => 'Quando si apre?';

  @override
  String get reviewLetter => 'La tua lettera';

  @override
  String get reviewSealedWhenChosenHint =>
      'Una volta sigillato, non potrai leggerlo finché non sceglierai di aprirlo.';

  @override
  String get reviewSealButton => 'Sigilla messaggio';

  @override
  String get reviewEdit => 'Modifica';

  @override
  String reviewSealedUntil(String delivery) {
    return 'Sigillato fino a $delivery.';
  }

  @override
  String get reviewSealedWhenChosen => 'Sigillato. Aprilo quando vuoi.';

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get settingsSectionWriting => 'Scrittura';

  @override
  String get settingsSectionAppearance => 'Aspetto';

  @override
  String get settingsSectionLetters => 'Le tue lettere';

  @override
  String get settingsSectionAbout => 'Informazioni';

  @override
  String get settingsAppearance => 'Aspetto';

  @override
  String get appearanceSystem => 'Sistema';

  @override
  String get appearanceLight => 'Chiaro';

  @override
  String get appearanceDark => 'Scuro';

  @override
  String get settingsPrivacy => 'Privacy e dati';

  @override
  String get settingsTutorial => 'Come funziona Laternote';

  @override
  String get settingsExport => 'Esporta lettere';

  @override
  String get settingsExportSubtitle =>
      'Salva una copia di tutte le lettere in un file';

  @override
  String get settingsImport => 'Importa lettere';

  @override
  String get settingsImportSubtitle => 'Aggiungi lettere da un file esportato';

  @override
  String get settingsVersion => 'Versione';

  @override
  String settingsVersionValue(String version, String build) {
    return '$version ($build)';
  }

  @override
  String get settingsVersionUnavailable => 'Non disponibile';

  @override
  String get settingsMadeBy => 'Fatto da Althenos';

  @override
  String get settingsMadeByHint => 'Apre althenos.com nel browser';

  @override
  String get exportWarningTitle => 'Esportare le lettere?';

  @override
  String get exportWarningBody =>
      'Il file non è cifrato. Contiene il testo di tutte le lettere, anche di quelle sigillate, e chiunque abbia il file può leggerle.';

  @override
  String get exportSave => 'Salva sul dispositivo';

  @override
  String get exportShare => 'Condividi';

  @override
  String get exportSaved => 'Lettere salvate';

  @override
  String get settingsBackupFolder => 'Cartella di backup';

  @override
  String get settingsBackupFolderOff =>
      'Disattivata. Tieni una copia delle lettere in una cartella come iCloud Drive o Google Drive';

  @override
  String settingsBackupFolderOn(String folder) {
    return 'Backup in $folder';
  }

  @override
  String settingsBackupLast(String when) {
    return 'Ultimo backup: $when';
  }

  @override
  String settingsBackupFailed(String folder, String reason) {
    return 'Il backup in $folder non funziona. $reason';
  }

  @override
  String get settingsBackUpNow => 'Esegui backup ora';

  @override
  String settingsBackUpNowSubtitle(String file, String folder) {
    return 'Sostituisci $file in $folder con tutte le lettere';
  }

  @override
  String get backupWarningTitle => 'Fare il backup in una cartella?';

  @override
  String get backupWarningBody =>
      'Il file di backup non è cifrato. Contiene il testo di tutte le lettere, anche di quelle sigillate, e chiunque possa aprire la cartella può leggerle. Laternote lo aggiorna ogni volta che le lettere cambiano.';

  @override
  String get backupChooseFolder => 'Scegli cartella';

  @override
  String backupFolderBody(String file, String folder) {
    return 'Laternote sostituisce $file in $folder ogni volta che le lettere cambiano. Non va mai online: è l\'app a cui appartiene la cartella, come iCloud Drive, a sincronizzarla.';
  }

  @override
  String get backupChangeFolder => 'Cambia cartella';

  @override
  String get backupChooseAgain => 'Scegli di nuovo la cartella';

  @override
  String get backupTurnOff => 'Disattiva';

  @override
  String get backupFoundTitle => 'Questa cartella contiene già un backup';

  @override
  String backupFoundBody(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Il backup in $folder contiene $count lettere che non sono su questo dispositivo. Aggiungile qui, oppure sostituisci il backup e perdile.',
      one:
          'Il backup in $folder contiene 1 lettera che non è su questo dispositivo. Aggiungila qui, oppure sostituisci il backup e perdila.',
    );
    return '$_temp0';
  }

  @override
  String backupFoundUnreadable(String folder) {
    return 'Laternote non riesce a leggere il backup in $folder. Se usi questa cartella, verrà sostituito.';
  }

  @override
  String get backupFoundAdd => 'Aggiungi lettere';

  @override
  String get backupFoundReplace => 'Sostituisci backup';

  @override
  String backupFailedNotice(String reason) {
    return 'Backup automatico non riuscito. $reason';
  }

  @override
  String get backupPromptTitle => 'Vuoi tenere una copia delle lettere?';

  @override
  String get backupPromptBody =>
      'Le tue lettere sono su questo dispositivo: se lo perdi, potresti perdere anche loro. Scegli una cartella, per esempio in iCloud Drive o Google Drive, e Laternote vi terrà una copia aggiornata. Puoi farlo anche più tardi dalle Impostazioni.';

  @override
  String get backupPromptBodyAndroid =>
      'Le tue lettere sono solo su questo dispositivo: se lo perdi, perdi anche loro. Scegli una cartella, per esempio in Google Drive, e Laternote vi terrà una copia aggiornata. Puoi farlo anche più tardi dalle Impostazioni, oppure esportare da lì le lettere.';

  @override
  String get backupPromptLater => 'Chiedimelo più tardi';

  @override
  String get backupPromptNotNow => 'Non ora';

  @override
  String get backupDone => 'Backup delle lettere eseguito';

  @override
  String get pdfAction => 'Stampa o salva come PDF';

  @override
  String get pdfPrint => 'Stampa';

  @override
  String get pdfPreparing => 'Preparazione del PDF…';

  @override
  String get pdfSaved => 'PDF salvato';

  @override
  String importAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lettere aggiunte',
      one: '1 lettera aggiunta',
      zero: 'Nessuna lettera nuova in questo file',
    );
    return '$_temp0';
  }

  @override
  String get tutorialSkip => 'Salta';

  @override
  String get tutorialBack => 'Indietro';

  @override
  String get tutorialNext => 'Avanti';

  @override
  String get tutorialFinish => 'Fine';

  @override
  String tutorialStep(int step, int total) {
    return 'Passo $step di $total';
  }

  @override
  String get tutorialWriteTitle => 'Scrivi al te del futuro';

  @override
  String get tutorialWriteBody =>
      'Scrivi un messaggio, poi scegli il giorno e l\'ora in cui dovrà aprirsi, oppure tienilo da aprire quando vorrai.';

  @override
  String get tutorialSealTitle => 'Sigillalo';

  @override
  String get tutorialSealBody =>
      'Una volta sigillato, non puoi leggere né modificare un messaggio finché non si apre. Puoi solo eliminarlo.';

  @override
  String get tutorialOpenTitle => 'Aprilo quando è pronto';

  @override
  String get tutorialOpenBody =>
      'Quando è il suo momento, lo trovi in Arrivate. Attiva le notifiche per saperlo.';

  @override
  String get tutorialDeviceTitle => 'Resta su questo dispositivo';

  @override
  String get tutorialDeviceBody =>
      'Non ci sono account né server. Dalle Impostazioni puoi tenere una copia dei messaggi in una cartella di backup, oppure esportarli.';

  @override
  String get privacyTitle => 'Privacy e dati';

  @override
  String get privacyDraftsTitle => 'Le bozze restano su questo dispositivo';

  @override
  String get privacyDraftsBody =>
      'Mentre scrivi, il testo della bozza viene salvato cifrato solo su questo dispositivo, e l\'immagine o il messaggio vocale che aggiungi vengono conservati con esso nella cartella dell\'app. Viene cancellato tutto quando sigilli o elimini la bozza, e nulla viene mai incluso nei backup. Le lettere che gli ospiti scrivono per una capsula vengono salvate allo stesso modo finché non la sigilli o la elimini.';

  @override
  String get privacySealedTitle =>
      'I messaggi sigillati restano su questo dispositivo';

  @override
  String get privacySealedBody =>
      'Laternote non ha account né server. I messaggi sigillati sono conservati su questo dispositivo insieme all\'orario di apertura e al fuso orario, o alla nota \"apri quando…\", e non lo lasciano mai, se non nei backup di iPhone e iPad, nel trasferimento a un nuovo dispositivo, nella cartella di backup che scegli, nelle esportazioni che fai tu o nelle lettere che mandi a qualcuno come file o codice QR. Una lettera mandata non è criptata, e chiunque ne riceva il file o ne scansioni il codice può aggiungerla. La fotocamera serve solo a scansionare una lettera che qualcuno ti mostra, e nulla di ciò che vede viene salvato.';

  @override
  String get privacyNotificationsTitle => 'Notifiche';

  @override
  String get privacyNotificationsBody =>
      'Una notifica dice solo che un messaggio è pronto, e da chi arriva quando qualcuno te l\'ha mandato, o il nome della capsula che si è aperta. Non contiene mai ciò che è stato scritto, quindi sulla schermata di blocco non compare nulla di privato. È il telefono stesso a programmarla quando sigilli un messaggio, quindi non viene inviato nulla.';

  @override
  String get privacyAppLockTitle => 'Blocco dell\'app';

  @override
  String get privacyAppLockBody =>
      'Puoi attivare il blocco dell\'app nelle Impostazioni. È il dispositivo a controllare volto, impronta o codice, e dice a Laternote solo se è andato a buon fine; Laternote non li vede e non li salva mai. Il blocco ferma chi prende in mano il tuo telefono, ma non cifra i file dell\'app.';

  @override
  String get privacyTrackingTitle => 'Nessun tracciamento';

  @override
  String get privacyTrackingBody =>
      'Laternote non ha analisi, pubblicità né segnalazione degli arresti anomali.';

  @override
  String get privacyDeletionTitle => 'Eliminare i messaggi';

  @override
  String get privacyDeletionBody =>
      'Disinstallare Laternote cancella i messaggi da questo dispositivo. Su iPhone e iPad la bozza può restare anche dopo la disinstallazione, quindi eliminala prima. Le copie nei backup del dispositivo o nei file che hai esportato restano finché non le elimini.';

  @override
  String get privacyBackupsTitle => 'Backup';

  @override
  String get privacyBackupsBody =>
      'Su iPhone e iPad i messaggi sigillati sono inclusi nel backup del dispositivo, quindi ripristinarlo li riporta indietro. Su Android non sono mai nel backup cloud del telefono: se lo perdi, perdi anche loro, a meno che tu non abbia scelto una cartella di backup o li abbia esportati. Da Android 9 in poi, il trasferimento diretto a un nuovo telefono può portarli con sé. Se scegli una cartella di backup, tutte le lettere vi vengono scritte ogni volta che cambiano, in un unico file non cifrato, e l\'app a cui appartiene la cartella, come iCloud Drive o Google Drive, può sincronizzarlo. Il sigillo segue l\'orologio di questo dispositivo: chi cambia l\'orologio o legge i file dell\'app può aprire un messaggio in anticipo.';

  @override
  String get notificationsTitle => 'Notifiche';

  @override
  String get notificationsOn => 'Attive. Saprai quando un messaggio si apre.';

  @override
  String get notificationsDenied =>
      'Disattivate. Tocca per attivarle nelle impostazioni del dispositivo.';

  @override
  String get notificationsUndecided => 'Disattivate. Tocca per attivarle.';

  @override
  String get notificationsUnavailable =>
      'Non disponibili su questo dispositivo.';

  @override
  String get notificationsPromptTitle => 'Sappi quando si apre';

  @override
  String get notificationsPromptContent =>
      'Ti invieremo una notifica quando un messaggio è pronto da leggere. Non mostra mai ciò che hai scritto.';

  @override
  String get notificationsNotNow => 'Non ora';

  @override
  String get notificationsTurnOn => 'Attiva';

  @override
  String get notificationReadyTitle => 'Un messaggio è pronto';

  @override
  String get notificationReadyBody => 'Tocca per aprire.';

  @override
  String get notificationChannelName => 'Messaggi pronti';

  @override
  String get errorInvalidLetterFile =>
      'Questa non è una lettera di Laternote, oppure è danneggiata. Non è stato aggiunto nulla.';

  @override
  String get errorOwnLetterFile =>
      'Questo file arriva da Laternote stessa, quindi non è stato aggiunto. Per dare la lettera a qualcuno, condividila con un\'altra app.';

  @override
  String get validationSenderEmpty => 'Scrivi da chi arriva la lettera.';

  @override
  String validationSenderTooLong(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Resta sotto i $maxString caratteri per il nome.';
  }

  @override
  String inboxFrom(String sender, String date) {
    return 'Da $sender, scritto il $date';
  }

  @override
  String messageFrom(String sender) {
    return 'Da $sender';
  }

  @override
  String notificationReadyFromTitle(String sender) {
    return 'Un messaggio da $sender è pronto';
  }

  @override
  String get sealedGive => 'Manda';

  @override
  String get giveTitle => 'Manda questa lettera a qualcuno';

  @override
  String get giveBody =>
      'Condividila come file, o mostra un codice QR se siete insieme. Nel suo Laternote resta sigillata fino alla sua data. In entrambi i casi non è criptata.';

  @override
  String get giveBodyWhenChosen =>
      'Condividila come file, o mostra un codice QR se siete insieme. Nel suo Laternote resta sigillata finché non sceglierà di aprirla. In entrambi i casi non è criptata.';

  @override
  String get giveFromLabel => 'Da';

  @override
  String get giveFromHint => 'Il tuo nome';

  @override
  String get giveShare => 'Condividi file';

  @override
  String get giveShowCode => 'Mostra codice QR';

  @override
  String giveFileName(String sender) {
    return 'Lettera da $sender';
  }

  @override
  String giveShareText(
    String sender,
    String date,
    String appStore,
    String googlePlay,
  ) {
    return 'Una lettera da $sender, sigillata fino al $date. Aprila con Laternote:\nApp Store: $appStore\nGoogle Play: $googlePlay\nCon l\'app installata, tocca il file, poi Condividi › Laternote.';
  }

  @override
  String giveShareTextWhenChosen(
    String sender,
    String appStore,
    String googlePlay,
  ) {
    return 'Una lettera da $sender, da aprire quando vuoi. Aprila con Laternote:\nApp Store: $appStore\nGoogle Play: $googlePlay\nCon l\'app installata, tocca il file, poi Condividi › Laternote.';
  }

  @override
  String get giveKeepTitle => 'Tenere la tua copia?';

  @override
  String get giveKeepBody =>
      'Tienila in Sigillate per vederla aprirsi anche per te, oppure rimuovila da questo dispositivo. La lettera che hai mandato resta com\'è.';

  @override
  String get giveKeep => 'Tieni';

  @override
  String get giveRemove => 'Rimuovi';

  @override
  String get settingsOpenLetter => 'Apri il file di una lettera';

  @override
  String get settingsOpenLetterSubtitle =>
      'Aggiungi una lettera che ti hanno mandato';

  @override
  String get settingsScanLetter => 'Scansiona una lettera';

  @override
  String get settingsScanLetterSubtitle =>
      'Aggiungi una lettera mostrata come codice QR';

  @override
  String get codesTitle => 'Mostra questa lettera';

  @override
  String get codesLabel => 'Codice QR della tua lettera';

  @override
  String get codesBody =>
      'Sull\'altro telefono apri Laternote, vai in Impostazioni, tocca Scansiona una lettera e inquadra qui.';

  @override
  String codesMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Questa lettera richiede $countString codici, mostrati uno dopo l\'altro. Tenete fermi i telefoni finché l\'altro non li ha letti tutti.';
  }

  @override
  String get codesDone => 'L\'ha ricevuta';

  @override
  String get scanTitle => 'Scansiona una lettera';

  @override
  String get scanCameraLabel => 'Vista della fotocamera';

  @override
  String get scanHint => 'Inquadra il codice QR sull\'altro telefono.';

  @override
  String scanProgress(int found, int total) {
    final intl.NumberFormat foundNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String foundString = foundNumberFormat.format(found);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$foundString codici letti su $totalString. Continua a inquadrarli.';
  }

  @override
  String get scanUnknownCode =>
      'Questo codice QR non è una lettera di Laternote.';

  @override
  String get scanOpenSettings => 'Apri impostazioni';

  @override
  String get errorCameraDenied =>
      'Per scansionare una lettera, consenti la fotocamera a Laternote nelle impostazioni del dispositivo.';

  @override
  String get errorCamera =>
      'La fotocamera non si può usare in questo momento. Riprova.';

  @override
  String get validationReplyEmpty => 'Scrivi qualcosa al te del passato.';

  @override
  String validationReplyTooLong(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Resta sotto i $maxString caratteri.';
  }

  @override
  String get validationReplyRefused =>
      'Ora non si può rispondere a questa lettera. Copia il testo, poi chiudi la lettera e riaprila.';

  @override
  String get validationAttachmentInCode =>
      'Un codice QR non può contenere un\'immagine o un messaggio vocale, quindi manda questa lettera come file.';

  @override
  String receiveAdded(String sender, String delivery) {
    return 'È arrivata una lettera da $sender. Si apre $delivery.';
  }

  @override
  String receiveAddedWhenChosen(String sender) {
    return 'È arrivata una lettera da $sender. Aprila quando vuoi.';
  }

  @override
  String receiveAddedReady(String sender) {
    return 'È arrivata una lettera da $sender, pronta da aprire.';
  }

  @override
  String get receiveAlreadyHave => 'Hai già questa lettera.';

  @override
  String get composePromptLabel => 'Serve uno spunto?';

  @override
  String get composePromptAnother => 'Un\'altra';

  @override
  String get composePromptDismiss => 'Nascondi la domanda';

  @override
  String get settingsAppLock => 'Blocco dell\'app';

  @override
  String get settingsAppLockSubtitle =>
      'Chiedi volto, impronta o codice per aprire Laternote. Nasconde le lettere a chi ha in mano il tuo telefono; non cifra i file dell\'app.';

  @override
  String get settingsAppLockNeedsDeviceLock =>
      'Per usarlo, imposta prima un codice, un\'impronta o lo sblocco con il volto nelle impostazioni del dispositivo.';

  @override
  String get appLockedTitle => 'Laternote è bloccata';

  @override
  String get appLockUnlock => 'Sblocca';

  @override
  String get appLockUnlockReason => 'Sblocca per vedere le tue lettere';

  @override
  String get appLockTurnOnReason =>
      'Conferma che sei tu per attivare il blocco dell\'app';

  @override
  String get appLockTurnOffReason =>
      'Conferma che sei tu per disattivare il blocco dell\'app';

  @override
  String get appLockRemovedTitle => 'Il blocco dell\'app è disattivato';

  @override
  String get appLockRemovedBody =>
      'Il dispositivo non ha più un codice, un\'impronta o lo sblocco con il volto, quindi Laternote non può bloccarsi. Impostane uno di nuovo per riattivare il blocco dell\'app nelle Impostazioni.';

  @override
  String get appLockContinue => 'Continua';

  @override
  String get errorUnlock => 'Sblocco non riuscito. Riprova.';

  @override
  String get settingsWritingPrompts => 'Spunti di scrittura';

  @override
  String get settingsWritingPromptsSubtitle =>
      'Suggerisci una domanda quando la lettera è vuota';

  @override
  String get writingPrompt1 => 'Cosa ti ha fatto sorridere oggi?';

  @override
  String get writingPrompt2 =>
      'Cosa speri che sarà cambiato quando leggerai queste righe?';

  @override
  String get writingPrompt3 =>
      'Per chi provi più gratitudine adesso, e perché?';

  @override
  String get writingPrompt4 =>
      'Cosa ti preoccupa in questo periodo e vorresti rivedere da lontano?';

  @override
  String get writingPrompt5 =>
      'Racconta una mattina qualunque della tua vita di adesso.';

  @override
  String get writingPrompt6 =>
      'Quale canzone ti gira in testa in questi giorni?';

  @override
  String get writingPrompt7 =>
      'Di cosa vai fiero o fiera senza che nessuno se ne sia accorto?';

  @override
  String get writingPrompt8 => 'Cosa vorresti ricordare di quest\'anno?';

  @override
  String get writingPrompt9 =>
      'Che consiglio ti daresti in una giornata difficile?';

  @override
  String get writingPrompt10 =>
      'Quale piccola abitudine speri di aver mantenuto?';

  @override
  String get writingPrompt11 => 'Che sensazione ti dà casa in questo momento?';

  @override
  String get writingPrompt12 =>
      'Con chi hai parlato oggi, e cosa ha significato per te?';

  @override
  String get writingPrompt13 => 'Cosa stai imparando in questo periodo?';

  @override
  String get writingPrompt14 => 'Su quale decisione hai ancora dei dubbi?';

  @override
  String get writingPrompt15 =>
      'Cosa ti ha fatto ridere fino alle lacrime di recente?';

  @override
  String get writingPrompt16 => 'Per cosa vorresti perdonarti?';

  @override
  String get writingPrompt17 =>
      'In quale posto ti senti più te stesso o te stessa?';

  @override
  String get writingPrompt18 =>
      'Qual è un sogno che non hai ancora raccontato a nessuno?';

  @override
  String get writingPrompt19 =>
      'Com\'è per te, adesso, un fine settimana perfetto?';

  @override
  String get writingPrompt20 => 'Cosa stai leggendo, guardando o ascoltando?';

  @override
  String get writingPrompt21 =>
      'Qual è una gentilezza che qualcuno ti ha fatto di recente?';

  @override
  String get writingPrompt22 => 'Cosa vorresti chiedere al te del futuro?';

  @override
  String get writingPrompt23 => 'Di cosa speri di aver smesso di preoccuparti?';

  @override
  String get writingPrompt24 =>
      'Descrivi quello che vedi da dove sei seduto o seduta.';

  @override
  String get writingPrompt25 =>
      'Quale promessa vuoi mantenere con te stesso o te stessa?';

  @override
  String get writingPrompt26 =>
      'Quale profumo o sapore ti ricorda questo momento della tua vita?';

  @override
  String get writingPrompt27 => 'Cosa aspetti con impazienza?';

  @override
  String get writingPrompt28 => 'Cosa stai ancora cercando di capire?';

  @override
  String get writingPrompt29 =>
      'Chi speri ti sia ancora vicino quando leggerai queste righe?';

  @override
  String get writingPrompt30 =>
      'Cosa vorresti che il te del futuro sapesse di oggi?';

  @override
  String get homeCapsuleTooltip => 'Capsula degli ospiti';

  @override
  String get homeCapsuleInProgressTooltip =>
      'Capsula degli ospiti, raccolta in corso';

  @override
  String get capsuleTitle => 'Capsula degli ospiti';

  @override
  String get capsuleIntro =>
      'Fai girare questo telefono: ogni ospite scrive una lettera e la firma. Poi le sigilli tutte insieme, e si apriranno insieme.';

  @override
  String get capsuleNameLabel => 'Nome della capsula';

  @override
  String get capsuleNameHint => 'Un giorno speciale';

  @override
  String get capsuleStart => 'Inizia la capsula';

  @override
  String get capsuleFirstGuest => 'Passa il telefono al primo ospite.';

  @override
  String get capsulePass =>
      'Grazie! La tua lettera è al sicuro. Passa il telefono al prossimo ospite.';

  @override
  String capsuleLettersSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lettere finora',
      one: '1 lettera finora',
      zero: 'Ancora nessuna lettera',
    );
    return '$_temp0';
  }

  @override
  String get capsuleWrite => 'Scrivi una lettera';

  @override
  String get capsuleBodyHint => 'Scrivi qui la tua lettera';

  @override
  String get capsuleBodyEmpty => 'Prima scrivi qualcosa.';

  @override
  String get capsuleDone => 'Fatto';

  @override
  String get capsuleDropLetterTitle => 'Eliminare questa lettera?';

  @override
  String get capsuleDropLetterContent => 'Non verrà aggiunta alla capsula.';

  @override
  String get capsuleForOwner => 'Esci dalla modalità ospiti';

  @override
  String get capsuleUnlockReason =>
      'Conferma che sei tu per uscire dalla modalità ospiti';

  @override
  String get capsuleLeaveTitle => 'Uscire dalla modalità ospiti?';

  @override
  String get capsuleLeaveContent =>
      'Solo per chi possiede questo telefono. Puoi passarlo di nuovo agli ospiti finché la capsula non è sigillata.';

  @override
  String get capsuleLeave => 'Esci';

  @override
  String get capsuleNotSealedYet =>
      'Non ancora sigillata. Fino ad allora le lettere sono salvate solo su questo dispositivo e non sono nei backup.';

  @override
  String get capsuleHandToGuests => 'Passa il telefono agli ospiti';

  @override
  String get capsuleSeal => 'Sigilla la capsula';

  @override
  String capsuleSealHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lettere verranno sigillate insieme. Nessuno potrà aggiungere lettere o leggerle finché non si apre.',
      one: '1 lettera verrà sigillata. Nessuno potrà aggiungere lettere o leggerle finché non si apre.',
      zero: 'Una volta sigillata, nessuno potrà aggiungere lettere o leggerle finché non si apre.',
    );
    return '$_temp0';
  }

  @override
  String get capsuleSealing => 'Sigillatura della capsula';

  @override
  String capsuleSealedUntil(String delivery) {
    return 'Capsula sigillata fino a $delivery.';
  }

  @override
  String get capsuleSealedWhenChosen =>
      'Capsula sigillata. Aprila quando vuoi.';

  @override
  String get capsuleDiscard => 'Elimina la capsula';

  @override
  String get capsuleDiscardTitle => 'Eliminare la capsula?';

  @override
  String get capsuleDiscardContent =>
      'Tutte le sue lettere verranno cancellate da questo dispositivo. L\'operazione non può essere annullata.';

  @override
  String get capsuleOpenContent =>
      'Tutte le sue lettere passeranno in Arrivate. L\'operazione non può essere annullata.';

  @override
  String get capsuleDeleteTitle => 'Eliminare questa capsula sigillata?';

  @override
  String capsuleDeleteContent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Le sue $count lettere non si apriranno mai.',
      one: 'La sua lettera non si aprirà mai.',
    );
    return '$_temp0 L\'operazione non può essere annullata.';
  }

  @override
  String get capsuleDeleted => 'Capsula eliminata.';

  @override
  String get capsuleOpening => 'Apertura della capsula…';

  @override
  String get capsuleUnavailable =>
      'Questa capsula non è disponibile. Forse è ancora sigillata, o le sue lettere sono state eliminate.';

  @override
  String capsuleLetterFrom(String sender) {
    return 'Da $sender';
  }

  @override
  String get validationCapsuleNameEmpty => 'Dai un nome alla capsula.';

  @override
  String validationCapsuleNameTooLong(int max) {
    return 'Resta sotto i $max caratteri per il nome della capsula.';
  }

  @override
  String get validationCapsuleEmpty => 'La capsula non ha ancora lettere.';

  @override
  String notificationReadyCapsuleTitle(String name) {
    return 'La capsula “$name” è pronta';
  }

  @override
  String get settingsSectionDevelopment => 'Sviluppo';

  @override
  String get settingsAddSamples => 'Aggiungi lettere di esempio';

  @override
  String get settingsAddSamplesSubtitle => 'Una di ogni tipo, per fare prove';

  @override
  String get settingsDeleteAll => 'Elimina tutte le lettere';

  @override
  String get settingsDeleteAllSubtitle => 'Sigillate, aperte e capsule';

  @override
  String get deleteAllTitle => 'Eliminare tutte le lettere?';

  @override
  String get deleteAllContent =>
      'Ogni lettera su questo dispositivo sarà eliminata per sempre, sigillata o aperta. Non si può annullare. Se hai scelto una cartella di backup, anche il prossimo backup automatico non avrà lettere.';

  @override
  String deleteAllDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lettere eliminate',
      one: '1 lettera eliminata',
      zero: 'Nessuna lettera da eliminare',
    );
    return '$_temp0';
  }
}
