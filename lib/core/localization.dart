part of '../main.dart';

bool greek(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'el';
String tr(BuildContext context, String text) =>
    greek(context) ? (_greek[text] ?? text) : text;
const _greek = <String, String>{
  'Settings': 'Ρυθμίσεις',
  'Back': 'Πίσω',
  'Appearance': 'Εμφάνιση',
  'Theme': 'Θέμα',
  'Light': 'Φωτεινό',
  'Dark': 'Σκούρο',
  'System': 'Συστήματος',
  'Always use light mode': 'Πάντα φωτεινό θέμα',
  'Always use dark mode': 'Πάντα σκούρο θέμα',
  'Follow device settings': 'Ακολουθεί τις ρυθμίσεις της συσκευής',
  'Storage': 'Αποθήκευση',
  'Download Backup': 'Λήψη αντιγράφου',
  'Save all lists and settings as JSON':
      'Αποθήκευση λιστών και ρυθμίσεων σε JSON',
  'Info': 'Πληροφορίες',
  'Developer': 'Δημιουργός',
  'Version': 'Έκδοση',
  'Save backup': 'Αποθήκευση αντιγράφου',
  'Backup download requested. Check Downloads or Files.':
      'Η λήψη ξεκίνησε. Ελέγξτε τις Λήψεις ή τα Αρχεία.',
  'Backup saved.': 'Το αντίγραφο αποθηκεύτηκε.',
  'Could not export backup. Please try again.':
      'Αποτυχία εξαγωγής. Δοκιμάστε ξανά.',
  'Language': 'Γλώσσα',
  'System default': 'Προεπιλογή συστήματος',
  'See patch notes': 'Δείτε τις αλλαγές',
  'Patch notes': 'Σημειώσεις έκδοσης',
  'Close': 'Κλείσιμο',
  'Latest changes': 'Τελευταίες αλλαγές',
  'Unified search for groups, lists, items and descriptions, with individual results and category counters.': 'Ενιαία αναζήτηση ομάδων, λιστών, στοιχείων και περιγραφών, με μεμονωμένα αποτελέσματα και μετρητές ανά κατηγορία.',
  'Search no longer requires item or description prefixes.':
      'Η αναζήτηση δεν απαιτεί πλέον ειδικά προθέματα.',
  'Import conflicts for lists and groups: replace, keep both or skip.': 'Επίλυση διπλοτύπων κατά την εισαγωγή λιστών και ομάδων: αντικατάσταση, διατήρηση και των δύο ή παράλειψη.',
  'Persistent duplicate indicators are excluded from JSON exports.':
      'Μόνιμα αναγνωριστικά διπλοτύπων που δεν εξάγονται στο JSON.',
  'Headers support 100 characters and descriptions support 500 characters, with multiline notes.': 'Τίτλοι έως 100 χαρακτήρες και περιγραφές έως 500 χαρακτήρες, με σημειώσεις πολλών γραμμών.',
  'Full-width list descriptions below header controls.':
      'Περιγραφές λιστών σε όλο το πλάτος κάτω από τα κουμπιά του τίτλου.',
  'Multiple lists can remain expanded; scrolling and outside taps no longer collapse them.': 'Πολλές λίστες μπορούν να παραμένουν ανοιχτές χωρίς να κλείνουν κατά την κύλιση ή το πάτημα εκτός λίστας.',
  'Tap a list header to expand or collapse it, or tap the more-items indicator to expand it.': 'Πάτημα στον τίτλο για ανάπτυξη ή σύμπτυξη, ή στην ένδειξη επιπλέον στοιχείων για ανάπτυξη.',
  'Animated expand and collapse arrows on list headers.':
      'Κινούμενα βέλη ανάπτυξης και σύμπτυξης στους τίτλους λιστών.',
  'Updated search instructions in the English and Greek app guide.':
      'Ενημερωμένες οδηγίες αναζήτησης στον αγγλικό και ελληνικό οδηγό.',
  'List groups with descriptions and dedicated pages.':
      'Ομάδες λιστών με περιγραφές και ξεχωριστές σελίδες.',
  'Move lists between groups, with counters and move notifications.':
      'Μεταφορά λιστών μεταξύ ομάδων, με μετρητές και ειδοποιήσεις μεταφοράς.',
  'Sort lists by added order, name or item count; sort items by added order or name.': 'Ταξινόμηση λιστών κατά σειρά προσθήκης, όνομα ή αριθμό στοιχείων και στοιχείων κατά σειρά προσθήκης ή όνομα.',
  'Natural alphabetical sorting with Greek, English and numeric support.': 'Φυσική αλφαβητική ταξινόμηση με υποστήριξη ελληνικών, αγγλικών και αριθμών.',
  'Global search across groups, with group location indicators.':
      'Καθολική αναζήτηση στις ομάδες, με ένδειξη της ομάδας κάθε λίστας.',
  'Search highlight animation and retained filters when the search field closes.': 'Κίνηση επισήμανσης αποτελεσμάτων και διατήρηση φίλτρων όταν κλείνει το πεδίο αναζήτησης.',
  'Import and export selected lists as JSON, including group membership.': 'Εισαγωγή και εξαγωγή επιλεγμένων λιστών σε JSON, μαζί με τη συμμετοχή τους σε ομάδες.',
  'Delete all lists and groups with an export prompt and a random confirmation code.': 'Διαγραφή όλων των λιστών και ομάδων με προτροπή εξαγωγής και τυχαίο κωδικό επιβεβαίωσης.',
  'Three-item previews for collapsed lists.':
      'Προεπισκόπηση τριών στοιχείων στις κλειστές λίστες.',
  'JetBrains Mono font, updated mobile scaling and removal of bottom fades.': 'Γραμματοσειρά JetBrains Mono, νέα κλίμακα για κινητά και κατάργηση των κάτω διαβαθμίσεων.',
  'Fixed unwanted search-field zoom on iOS PWA.':
      'Διόρθωση ανεπιθύμητης μεγέθυνσης του πεδίου αναζήτησης στο iOS PWA.',
  'Optional descriptions for lists and items.':
      'Προαιρετικές περιγραφές για λίστες και στοιχεία.',
  'Edit and delete items with a long press.':
      'Επεξεργαστείτε ή διαγράψτε στοιχεία με παρατεταμένο πάτημα.',
  'Search list names, item titles and descriptions.':
      'Αναζητήστε ονόματα λιστών, τίτλους και περιγραφές στοιχείων.',
  'Local storage and JSON backup export.':
      'Τοπική αποθήκευση και εξαγωγή αντιγράφου JSON.',
  'Installable web app with offline startup.':
      'Εγκαταστάσιμη web εφαρμογή με εκκίνηση χωρίς σύνδεση.',
  'Light and dark themes.': 'Φωτεινό και σκούρο θέμα.',
  'Bottom fade in Settings.': 'Εφέ διαβάθμισης στο κάτω μέρος των ρυθμίσεων.',
  'English and Greek interface.': 'Αγγλικό και ελληνικό περιβάλλον.',
  'Swipe right to return from Settings.':
      'Σύρετε δεξιά για επιστροφή από τις ρυθμίσεις.',
  'Patch notes available offline.': 'Σημειώσεις έκδοσης χωρίς σύνδεση.',
  'New list': 'Νέα λίστα',
  'Enter list name': 'Όνομα λίστας',
  'Create': 'Δημιουργία',
  'Enter a list name': 'Εισαγάγετε όνομα λίστας',
  'Cancel': 'Ακύρωση',
  'Rename list': 'Μετονομασία λίστας',
  'Save': 'Αποθήκευση',
  'Delete list?': 'Διαγραφή λίστας;',
  'Delete': 'Διαγραφή',
  'Edit item': 'Επεξεργασία στοιχείου',
  'Add item': 'Προσθήκη στοιχείου',
  'Title': 'Τίτλος',
  'Item title': 'Τίτλος στοιχείου',
  'Enter a title': 'Εισαγάγετε τίτλο',
  'Description': 'Περιγραφή',
  'Optional description': 'Προαιρετική περιγραφή',
  'Add': 'Προσθήκη',
  'Search lists': 'Αναζήτηση λιστών',
  'Clear search': 'Εκκαθάριση αναζήτησης',
  'My Lists': 'Οι λίστες μου',
  'Search lists and items': 'Αναζήτηση λιστών και στοιχείων',
  'Keep everything organized.': 'Κρατήστε τα πάντα οργανωμένα.',
  'Remove item': 'Αφαίρεση στοιχείου',
  'Delete list': 'Διαγραφή λίστας',
  'No items yet': 'Δεν υπάρχουν στοιχεία',
  'No lists yet': 'Δεν υπάρχουν λίστες',
  'Press + below to create your first list.':
      'Πατήστε + για να δημιουργήσετε την πρώτη λίστα.',
  'No lists found': 'Δεν βρέθηκαν λίστες',
  'No items found': 'Δεν βρέθηκαν στοιχεία',
  'No descriptions found': 'Δεν βρέθηκαν περιγραφές',
  'Try a different search.': 'Δοκιμάστε άλλη αναζήτηση.',
  'Saved on this device': 'Αποθηκεύτηκε στη συσκευή',
  'Saving changes…': 'Αποθήκευση αλλαγών…',
  'Changes not saved': 'Οι αλλαγές δεν αποθηκεύτηκαν',
  'Keep the app open and retry to protect your latest edits.':
      'Κρατήστε την εφαρμογή ανοιχτή και δοκιμάστε ξανά.',
  'Lists, items and appearance are stored locally. Cloud sync is not connected yet.': 'Οι λίστες, τα στοιχεία και η εμφάνιση αποθηκεύονται τοπικά. Ο συγχρονισμός δεν έχει συνδεθεί ακόμη.',
  'Retry save': 'Επανάληψη αποθήκευσης',
  'Retry': 'Δοκιμή ξανά',
  'App Guide': 'Οδηγός εφαρμογής',
  'Managing lists': 'Διαχείριση λιστών',
  'Managing items': 'Διαχείριση στοιχείων',
  'Search groups, lists, items and descriptions together. Results are grouped in that order. Item matches show only the matching item and its location. Search covers all groups on Home and the current group on group pages. Closing the search field keeps the results; clear the query to return to all lists.': 'Αναζητήστε ομάδες, λίστες, στοιχεία και περιγραφές ταυτόχρονα. Τα αποτελέσματα εμφανίζονται με αυτή τη σειρά. Για τα στοιχεία εμφανίζεται μόνο το αντίστοιχο στοιχείο και η θέση του. Στην αρχική οθόνη η αναζήτηση καλύπτει όλες τις ομάδες, ενώ μέσα σε ομάδα μόνο την τρέχουσα ομάδα. Το κλείσιμο του πεδίου διατηρεί τα αποτελέσματα. Καθαρίστε την αναζήτηση για επιστροφή στις λίστες.',
  'Searching': 'Αναζήτηση',
  'Unable to open saved data.': 'Αδυναμία ανοίγματος αποθηκευμένων δεδομένων.',
  'No new data will be written until storage opens successfully.':
      'Δεν θα εγγραφούν νέα δεδομένα μέχρι να ανοίξει η αποθήκευση.',
  'Choose how Phil\'s Lists looks on your device.':
      'Επιλέξτε την εμφάνιση της εφαρμογής στη συσκευή σας.',
  'Press + to create a list. Select a list to expand it, rename it, add items or delete it. Press outside to collapse it.': 'Πατήστε + για νέα λίστα. Επιλέξτε μια λίστα για ανάπτυξη, μετονομασία, προσθήκη ή διαγραφή. Πατήστε έξω για σύμπτυξη.',
  'Add items using the + inside a selected list. Press and hold an item to edit or delete it. Group, list and item names support 100 characters and descriptions support 500 characters, including line breaks.': 'Προσθέστε στοιχεία με το + μέσα στην επιλεγμένη λίστα. Πατήστε παρατεταμένα ένα στοιχείο για επεξεργασία ή διαγραφή. Τα ονόματα ομάδων, λιστών και στοιχείων υποστηρίζουν 100 χαρακτήρες και οι περιγραφές 500 χαρακτήρες, μαζί με αλλαγές γραμμής.',
};
