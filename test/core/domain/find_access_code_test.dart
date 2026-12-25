// The Codice di accesso of a mail (#466): what is one, in Italian and English, and what looks like one and is not.
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/core/domain/access_code.dart';
import 'package:postino/core/domain/find_access_code.dart';

void main() {
  const codes = {
    'Il tuo codice di verifica è 482913': '482913',
    'Il tuo codice di verifica è: 482 913. Scade tra 10 minuti.': '482913',
    '482913 è il tuo codice di accesso': '482913',
    '482913 è il tuo codice\nUsalo per accedere. Scade tra 5 minuti.': '482913',
    'Codice OTP: 7391': '7391',
    'Usa il codice monouso 55120934 per accedere': '55120934',
    'Ecco il codice di sicurezza per il tuo account:\n\n\n 90 \n\n 640 217 \n\nNon condividerlo': '640217',
    'Your verification code is 104-882': '104882',
    '104882 is your Example verification code': '104882',
    'G-104882 is your Google verification code.': '104882',
    'Your code: 5521\nIt expires in 10 minutes.': '5521',
    'Your one-time password\n4\n8\n2\n9\n1\n3\nDo not share it with anyone': '482913',
    'Enter this code to sign in. K7D-9QX is your login code': 'K7D-9QX',
    'Security code: X7K2PQ': 'X7K2PQ',
    'Use this verification code to finish signing in to your account at Example. The request came from Chrome on '
            'Windows. 337201':
        '337201',
    'Codice di verifica: 482913. Richiesto il 12/03/2026 alle 10:45. Assistenza 800 123 456.': '482913',
    'Il codice OTP da utilizzare è 482913. Non condividerlo': '482913',
    "Il codice OTP per autorizzare l'operazione di importo 45,00 € è: 482913. Scade tra 5 minuti": '482913',
    "Il codice temporaneo per completare l'accesso è 482913": '482913',
    'Il codice per accedere a SPID è 482913': '482913',
    'Use 482913 as your login code': '482913',
    // The subject and the body say it twice.
    '482913 is your login code\nYour login code is 482913': '482913',
    'Codice d’accesso 482913': '482913',
    'Your verification code is \u200b482913 https://example.com/v?code=991122': '482913',
  };
  codes.forEach((text, value) {
    test('«${text.replaceAll('\n', ' ')}»', () => expect(findAccessCode(text)?.value, value));
  });

  const none = {
    'no number': 'Il tuo codice di verifica è in arrivo',
    'a discount': 'Usa il codice 202512 per il 20% di sconto. Scade domani, accedi al sito.',
    'a named discount': 'Your code SAVE20 expires tomorrow, sign in now',
    'an order': 'Il tuo ordine 482913 è in viaggio. Accedi per seguirlo.',
    'an order in a mail about an access code': 'Codice di sicurezza della carta non valido per ordine 482913',
    'an amount': 'Codice di verifica non richiesto: hai speso 4829,13 €',
    'an amount before its currency': 'Security code accepted. Total 482913 EUR',
    'an amount after its currency': 'Security code accepted. Total EUR 482913',
    'a date': 'Codice di accesso inviato il 12/03/2026',
    'a year': 'Security code policy 2026',
    'a phone': 'Non dare a nessuno il codice di sicurezza. Chiama il numero verde 800 123 456',
    'an international phone': 'Never share your security code. +39 347 1234567',
    'a time': 'Verification code sent at 10:45',
    'how long it lasts': 'Il codice OTP scade tra 1440 minuti',
    'a booking': 'Your confirmation code is 482913. Your booking expires, sign in to manage it.',
    'a pickup': 'Il tuo codice per il ritiro è 482913, scade domani',
    'two codes': 'Your verification code is 482913. Your verification code is 104882.',
    'a meeting': 'Join the meeting. Meeting ID: 821 2345 6789. Passcode: 482913',
    'a door': 'Your access code for the apartment is 4829. Check-in from 15',
    'a card': 'Codice di accesso richiesto per la carta che termina con 4829',
    'a link': 'Verification code: https://example.com/482913',
    'an address': 'Verification code from 482913@example.com',
    'a long number': 'Codice di verifica 4829134829134',
    'a sample': 'Verification code: 000000',
    'a code nobody says is for access': 'Il tuo codice è 482913',
    'a word in capitals': 'SECURITY CODE REQUIRED WINDOWS1',
    'nothing about a code': 'Riunione alle 1030, stanza 4821',
    'an order after a sentence': 'Codice OTP confermato. Il tuo ordine è 482913',
    'an order id': 'Your order confirmed with security code. Order ID 482913',
    'an order id under its label': 'Security code confirmed, you can sign in\nCase ID\n482913\nThanks',
    'a help line': 'Codice di sicurezza modificato. Se non hai fatto accesso: Assistenza 48291357',
    'an amount with its name': 'Codice di sicurezza verificato, accesso riuscito. Importo: 1500',
    'an amount before the phrase': 'Totale 1500. Codice di sicurezza verificato',
    'a discount after a sentence': 'Codice di verifica non più richiesto per accedere. Usa SCONTO20 entro domani',
    'a day without slashes': 'Il codice di sicurezza è cambiato. 12032026. Se non hai fatto accesso scrivici',
    'a receipt': 'Ricevuta POS. Codice di autorizzazione 482913. Conserva questa ricevuta',
    'a case': 'Your verification code was changed. If you did not sign in, Case ID 48291357',
    'a policy': 'La tua polizza 48291357 è attiva. Non condividere mai il codice OTP',
    'a customer code': 'Il tuo codice cliente è 482913. Accedi con il codice',
    'a supply': 'Accedi alla tua area. Codice fornitura: 48291357',
    'a SIM': 'Codice di attivazione SIM: 48291357. Accedi',
    'a customer code in English': 'Never share your PIN. Customer code: 48291357',
    'a payment': 'Payment approved. Authorization code: 482913. Card expires 12/28',
    'a payment in Italian': 'Pagamento approvato. Codice di autorizzazione: 482913. Accedi per i dettagli',
    'a place': 'Your sign-in code was used to log in from San Francisco, CA 94104',
    'empty': '',
  };
  none.forEach((what, text) {
    test('not $what', () => expect(findAccessCode(text), isNull));
  });

  // A list reads every row at each rebuild: no text may take time that grows out of its length.
  for (final MapEntry(key: what, value: text) in {
    'many numbers after a phrase': 'verification code ${'482 ' * 5000}',
    'many codes before phrases': '482913 verification code ' * 500,
    'the words of the link, repeated': '482913${' il tuo' * 200} x x otp',
    'an indented mail': '482913${' ' * 5000}Enter it in the app to finish. This verification code expires',
    'a long word': 'verification code ${'a' * 10000}',
    'capitals and spaces': 'otp ${'AB1 - ' * 2000}',
  }.entries) {
    test('quickly: $what', () {
      final watch = Stopwatch()..start();
      findAccessCode(text);
      expect(watch.elapsedMilliseconds, lessThan(500));
    });
  }

  test('the code as shown and as said', () {
    expect(const AccessCode('482913').grouped, '482 913');
    expect(const AccessCode('48291357').grouped, '4829 1357');
    expect(const AccessCode('7391').grouped, '7391');
    expect(const AccessCode('K7D-9QX').grouped, 'K7D-9QX');
    expect(const AccessCode('482913').spelled, '4 8 2 9 1 3');
    expect('${const AccessCode('482913')}', isNot(contains('482913')));
  });
}
