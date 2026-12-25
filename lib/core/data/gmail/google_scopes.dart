/// The whole mail of the Account: the one scope every Gmail Account has.
const gmailScope = 'https://mail.google.com/';

/// The hidden folder of the app in Drive, the one permission of the Spazio di sincronizzazione (ADR 0026).
const driveScope = 'https://www.googleapis.com/auth/drive.appdata';

/// Creates and deletes the Gmail filters, for the Regole (ADR 0010): narrower than `gmail.settings.basic`, which
/// opens every other setting too.
const rulesScope = 'https://www.googleapis.com/auth/gmail.settings.filters';
