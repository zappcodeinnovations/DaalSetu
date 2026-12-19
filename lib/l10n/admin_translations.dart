/// Translation dictionaries for English, Hindi, Marathi, and Gujarati
/// covering Admin panel dashboards, tour steps, drawers, and modules.
/// Keys already present in [BuyerTranslations] are intentionally omitted here
/// so there are zero key collisions when merged in [AppTranslations].
class AdminTranslations {
  AdminTranslations._();

  static const Map<String, String> en = {
    // Admin Tour
    'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.':
        'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.',
    'Admin Menu': 'Admin Menu',
    'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.':
        'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.',
    'Switch App Language': 'Switch App Language',
    'Switch between English, Hindi, Marathi, and Gujarati at any time.':
        'Switch between English, Hindi, Marathi, and Gujarati at any time.',
    'Platform Overview': 'Platform Overview',
    'Monitor total users, active companies, live offers, and pending approvals at a glance.':
        'Monitor total users, active companies, live offers, and pending approvals at a glance.',
    'Quick Actions & Modules': 'Quick Actions & Modules',
    'View recent platform activity, approvals, and admin actions.':
        'View recent platform activity, approvals, and admin actions.',
    'Jump straight to key admin workflows like KYC review, offers, delivery challans, and bills.':
        'Jump straight to key admin workflows like KYC review, offers, delivery challans, and bills.',
    'Admin Notifications': 'Admin Notifications',
    'Stay updated on new registrations, deal approvals, and dispatch alerts.':
        'Stay updated on new registrations, deal approvals, and dispatch alerts.',

    // Admin Dashboard & Core Modules
    'Admin Dashboard': 'Admin Dashboard',
    'User Management': 'User Management',
    'Registered Companies': 'Registered Companies',
    'Brokerage Bills': 'Brokerage Bills',
    'Branch Reports': 'Branch Reports',
    'Branch Settings': 'Branch Settings',
    'Permissions Matrix': 'Permissions Matrix',
    'Roles & Access': 'Roles & Access',
    'Category Master': 'Category Master',
    'Category Requests': 'Category Requests',
    'Complaints': 'Complaints',
    'Transport Bids': 'Transport Bids',
    'Admin Panel': 'Admin Panel',
    'Pending Approvals': 'Pending Approvals',
    'Live Offers': 'Live Offers',
    'Active Companies': 'Active Companies',
    'Total Users': 'Total Users',
    'Unable to load dashboard': 'Unable to load dashboard',
    'Trading KPIs': 'Trading KPIs',
    'Open navigation menu': 'Open navigation menu',
    'Search pages and users': 'Search pages and users',
    'Watch the Admin Dashboard walkthrough again':
        'Watch the Admin Dashboard walkthrough again',
    'Branch analytics, GTV & fulfillment metrics':
        'Branch analytics, GTV & fulfillment metrics',
    'Configure enterprise cross-branch permissions':
        'Configure enterprise cross-branch permissions',
    'Global role-based access control rules':
        'Global role-based access control rules',

    // Admin drawer menu
    'MASTERS': 'MASTERS',
    'Salesman': 'Salesman',
    'User KYCs': 'User KYCs',
    'Sub-Category Master': 'Sub-Category Master',
    'Brand Master': 'Brand Master',
    'Product Tags': 'Product Tags',
    'User Tags': 'User Tags',
    'Registered Drivers': 'Registered Drivers',
    'Registered Vehicles': 'Registered Vehicles',
    'Create Offer': 'Create Offer',
    'Buyer Requirements': 'Buyer Requirements',
    'Offer Images': 'Offer Images',
    'Offer Video': 'Offer Video',
    'Branch Requests': 'Branch Requests',
    'Branch Master': 'Branch Master',
    'Create Challan': 'Create Challan',
    'ACCOUNTING': 'ACCOUNTING',
    'Billing Companies': 'Billing Companies',
    'REPORTS & ANALYTICS': 'REPORTS & ANALYTICS',
    'Policy Pages': 'Policy Pages',
    'Permissions': 'Permissions',
    'Failed to load menu.\n@error': 'Failed to load menu.\n@error',

    // Settings
    'You are in the @panel panel': 'You are in the @panel panel',
    'Click Open to view the official @title in your browser:':
        'Click Open to view the official @title in your browser:',
    'Open link': 'Open',
    'Delete account?': 'Delete account?',
    'Your account will be deactivated and you will be signed out. Existing business records will be preserved for audit purposes.':
        'Your account will be deactivated and you will be signed out. Existing business records will be preserved for audit purposes.',
    'Current password': 'Current password',

    // Admin notifications
    'Platform alerts & operational notices': 'Platform alerts & operational notices',
    'Mark all as read': 'Mark all as read',
    'Search notifications': 'Search notifications',
    'Unread': 'Unread',
    'Trades': 'Trades',

    // Pop-ups (AppSnackbar)
    'OK': 'OK',
    'Something went wrong': 'Something went wrong',
    'Please wait': 'Please wait',
    'Something went wrong. Please try again.': 'Something went wrong. Please try again.',
    'Please enter your current password.': 'Please enter your current password.',
    'Could not open link': 'Could not open link',
  };

  static const Map<String, String> hi = {
    // Admin Tour
    'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.':
        'एडमिन डैशबोर्ड में सब कुछ कहाँ है, यह देखने के लिए 30 सेकंड का त्वरित टूर लें।',
    'Admin Menu': 'एडमिन मेनू',
    'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.':
        'यूज़र्स, ऑफ़र, ब्रोकरेज बिल, रिपोर्ट्स, रोल्स और ब्रांच सेटिंग्स खोलने के लिए साइड ड्रॉअर खोलें।',
    'Switch App Language': 'ऐप भाषा बदलें',
    'Switch between English, Hindi, Marathi, and Gujarati at any time.':
        'किसी भी समय अंग्रेज़ी, हिंदी, मराठी और गुजराती के बीच बदलें।',
    'Platform Overview': 'प्लेटफ़ॉर्म अवलोकन',
    'Monitor total users, active companies, live offers, and pending approvals at a glance.':
        'कुल यूज़र्स, सक्रिय कंपनियाँ, लाइव ऑफ़र और लंबित स्वीकृतियाँ एक नज़र में देखें।',
    'Quick Actions & Modules': 'त्वरित कार्य और मॉड्यूल',
    'View recent platform activity, approvals, and admin actions.':
        'हाल की प्लेटफ़ॉर्म गतिविधि, स्वीकृतियाँ और एडमिन कार्य देखें।',
    'Jump straight to key admin workflows like KYC review, offers, delivery challans, and bills.':
        'KYC समीक्षा, ऑफ़र, डिलीवरी चालान और बिल जैसे मुख्य एडमिन कार्यों पर सीधे जाएं।',
    'Admin Notifications': 'एडमिन सूचनाएं',
    'Stay updated on new registrations, deal approvals, and dispatch alerts.':
        'नए पंजीकरण, डील स्वीकृति और डिस्पैच अलर्ट की जानकारी तुरंत पाएं।',

    // Admin Dashboard & Core Modules
    'Admin Dashboard': 'एडमिन डैशबोर्ड',
    'User Management': 'यूज़र प्रबंधन',
    'Registered Companies': 'पंजीकृत कंपनियाँ',
    'Brokerage Bills': 'ब्रोकरेज बिल',
    'Branch Reports': 'ब्रांच रिपोर्ट्स',
    'Branch Settings': 'ब्रांच सेटिंग्स',
    'Permissions Matrix': 'अनुमति मैट्रिक्स',
    'Roles & Access': 'रोल्स और एक्सेस',
    'Category Master': 'श्रेणी मास्टर',
    'Category Requests': 'श्रेणी अनुरोध',
    'Complaints': 'शिकायतें',
    'Transport Bids': 'ट्रांसपोर्ट बोलियाँ',
    'Admin Panel': 'एडमिन पैनल',
    'Pending Approvals': 'लंबित स्वीकृतियाँ',
    'Live Offers': 'लाइव ऑफ़र',
    'Active Companies': 'सक्रिय कंपनियाँ',
    'Total Users': 'कुल यूज़र्स',
    'Unable to load dashboard': 'डैशबोर्ड लोड करने में असमर्थ',
    'Trading KPIs': 'ट्रेडिंग KPIs',
    'Open navigation menu': 'नेविगेशन मेनू खोलें',
    'Search pages and users': 'पेज और यूज़र्स खोजें',
    'Watch the Admin Dashboard walkthrough again':
        'एडमिन डैशबोर्ड वॉकथ्रू फिर से देखें',
    'Branch analytics, GTV & fulfillment metrics':
        'ब्रांच एनालिटिक्स, GTV और पूर्ति मेट्रिक्स',
    'Configure enterprise cross-branch permissions':
        'एंटरप्राइज़ क्रॉस-ब्रांच अनुमतियाँ कॉन्फ़िगर करें',
    'Global role-based access control rules':
        'ग्लोबल रोल-आधारित एक्सेस नियंत्रण नियम',

    // Admin drawer menu
    'MASTERS': 'मास्टर लिस्ट',
    'Salesman': 'सेल्समैन',
    'User KYCs': 'यूज़र KYC',
    'Sub-Category Master': 'सब-कैटेगरी लिस्ट',
    'Brand Master': 'ब्रांड लिस्ट',
    'Product Tags': 'प्रोडक्ट टैग',
    'User Tags': 'यूज़र टैग',
    'Registered Drivers': 'रजिस्टर्ड ड्राइवर',
    'Registered Vehicles': 'रजिस्टर्ड गाड़ियाँ',
    'Create Offer': 'ऑफ़र बनाएं',
    'Buyer Requirements': 'खरीदार की ज़रूरतें',
    'Offer Images': 'ऑफ़र फ़ोटो',
    'Offer Video': 'ऑफ़र वीडियो',
    'Branch Requests': 'ब्रांच रिक्वेस्ट',
    'Branch Master': 'ब्रांच लिस्ट',
    'Create Challan': 'चालान बनाएं',
    'ACCOUNTING': 'हिसाब-किताब',
    'Billing Companies': 'बिलिंग कंपनियाँ',
    'REPORTS & ANALYTICS': 'रिपोर्ट और आंकड़े',
    'Policy Pages': 'पॉलिसी पेज',
    'Permissions': 'परमिशन',
    'Failed to load menu.\n@error': 'मेनू लोड नहीं हो पाया।\n@error',

    // Settings
    'You are in the @panel panel': 'अभी आप @panel पैनल में हैं',
    'Click Open to view the official @title in your browser:':
        '@title देखने के लिए "खोलें" दबाएं, यह ब्राउज़र में खुलेगा:',
    'Open link': 'खोलें',
    'Delete account?': 'अकाउंट डिलीट करें?',
    'Your account will be deactivated and you will be signed out. Existing business records will be preserved for audit purposes.':
        'आपका अकाउंट बंद कर दिया जाएगा और आप लॉगआउट हो जाएंगे। पुराने कारोबार के रिकॉर्ड जांच के लिए सुरक्षित रहेंगे।',
    'Current password': 'अभी का पासवर्ड',

    // Admin notifications
    'Platform alerts & operational notices': 'ऐप की ज़रूरी सूचनाएं और अपडेट',
    'Mark all as read': 'सब पढ़ा हुआ करें',
    'Search notifications': 'सूचनाएं खोजें',
    'Unread': 'बिना पढ़े',
    'Trades': 'सौदे',

    // Pop-ups (AppSnackbar)
    'OK': 'ठीक है',
    'Something went wrong': 'कुछ गड़बड़ हो गई',
    'Please wait': 'थोड़ा रुकिए',
    'Something went wrong. Please try again.': 'कुछ गड़बड़ हो गई। फिर से कोशिश करें।',
    'Please enter your current password.': 'कृपया अपना अभी का पासवर्ड डालें।',
    'Could not open link': 'लिंक नहीं खुल पाया',
  };

  static const Map<String, String> mr = {
    // Admin Tour
    'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.':
        'अॅडमिन डॅशबोर्डवर सर्व काही कुठे आहे हे पाहण्यासाठी ३० सेकंदांचा झटपट टूर घ्या.',
    'Admin Menu': 'अॅडमिन मेनू',
    'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.':
        'युझर्स, ऑफर्स, ब्रोकरेज बिले, रिपोर्ट्स, रोल्स आणि ब्रँच सेटिंग्ज उघडण्यासाठी साइड ड्रॉवर उघडा.',
    'Switch App Language': 'अॅपची भाषा बदला',
    'Switch between English, Hindi, Marathi, and Gujarati at any time.':
        'कधीही इंग्रजी, हिंदी, मराठी आणि गुजराती यापैकी भाषा निवडा.',
    'Platform Overview': 'प्लॅटफॉर्म आढावा',
    'Monitor total users, active companies, live offers, and pending approvals at a glance.':
        'एकूण युझर्स, सक्रिय कंपन्या, थेट ऑफर्स आणि प्रलंबित मंजुरी एका दृष्टीक्षेपात पहा.',
    'Quick Actions & Modules': 'जलद कृती आणि मॉड्यूल्स',
    'View recent platform activity, approvals, and admin actions.':
        'अलीकडील प्लॅटफॉर्म क्रियाकलाप, मंजुरी आणि अॅडमिन कृती पहा.',
    'Jump straight to key admin workflows like KYC review, offers, delivery challans, and bills.':
        'KYC तपासणी, ऑफर्स, डिलिव्हरी चलन आणि बिले या मुख्य कामांवर थेट जा.',
    'Admin Notifications': 'अॅडमिन सूचना',
    'Stay updated on new registrations, deal approvals, and dispatch alerts.':
        'नवीन नोंदणी, डील मंजुरी आणि डिस्पॅच अलर्टबद्दल अद्ययावत रहा.',

    // Admin Dashboard & Core Modules
    'Admin Dashboard': 'अॅडमिन डॅशबोर्ड',
    'User Management': 'युझर व्यवस्थापन',
    'Registered Companies': 'नोंदणीकृत कंपन्या',
    'Brokerage Bills': 'ब्रोकरेज बिले',
    'Branch Reports': 'ब्रँच रिपोर्ट्स',
    'Branch Settings': 'ब्रँच सेटिंग्ज',
    'Permissions Matrix': 'परवानगी मॅट्रिक्स',
    'Roles & Access': 'रोल्स आणि प्रवेश',
    'Category Master': 'श्रेणी मास्टर',
    'Category Requests': 'श्रेणी विनंत्या',
    'Complaints': 'तक्रारी',
    'Transport Bids': 'ट्रान्सपोर्ट बोली',
    'Admin Panel': 'अॅडमिन पॅनेल',
    'Pending Approvals': 'प्रलंबित मंजुरी',
    'Live Offers': 'थेट ऑफर्स',
    'Active Companies': 'सक्रिय कंपन्या',
    'Total Users': 'एकूण युझर्स',
    'Unable to load dashboard': 'डॅशबोर्ड लोड करता आला नाही',
    'Trading KPIs': 'ट्रेडिंग KPIs',
    'Open navigation menu': 'नेव्हिगेशन मेनू उघडा',
    'Search pages and users': 'पेजेस आणि युझर्स शोधा',
    'Watch the Admin Dashboard walkthrough again':
        'अॅडमिन डॅशबोर्ड वॉकथ्रू पुन्हा पहा',
    'Branch analytics, GTV & fulfillment metrics':
        'ब्रँच अॅनालिटिक्स, GTV आणि पूर्तता मेट्रिक्स',
    'Configure enterprise cross-branch permissions':
        'एंटरप्राइझ क्रॉस-ब्रँच परवानग्या कॉन्फिगर करा',
    'Global role-based access control rules':
        'ग्लोबल रोल-आधारित प्रवेश नियंत्रण नियम',

    // Admin drawer menu
    'MASTERS': 'मास्टर यादी',
    'Salesman': 'सेल्समन',
    'User KYCs': 'युझर KYC',
    'Sub-Category Master': 'सब-कॅटेगरी यादी',
    'Brand Master': 'ब्रँड यादी',
    'Product Tags': 'प्रॉडक्ट टॅग',
    'User Tags': 'युझर टॅग',
    'Registered Drivers': 'नोंदणी झालेले ड्रायव्हर',
    'Registered Vehicles': 'नोंदणी झालेल्या गाड्या',
    'Create Offer': 'ऑफर तयार करा',
    'Buyer Requirements': 'खरेदीदारांच्या गरजा',
    'Offer Images': 'ऑफर फोटो',
    'Offer Video': 'ऑफर व्हिडिओ',
    'Branch Requests': 'ब्रँच विनंत्या',
    'Branch Master': 'ब्रँच यादी',
    'Create Challan': 'चलन तयार करा',
    'ACCOUNTING': 'हिशोब',
    'Billing Companies': 'बिलिंग कंपन्या',
    'REPORTS & ANALYTICS': 'रिपोर्ट आणि आकडेवारी',
    'Policy Pages': 'पॉलिसी पेज',
    'Permissions': 'परवानग्या',
    'Failed to load menu.\n@error': 'मेनू लोड झाला नाही.\n@error',

    // Settings
    'You are in the @panel panel': 'तुम्ही सध्या @panel पॅनेलमध्ये आहात',
    'Click Open to view the official @title in your browser:':
        '@title पाहण्यासाठी "उघडा" दाबा, ते ब्राउझरमध्ये उघडेल:',
    'Open link': 'उघडा',
    'Delete account?': 'अकाउंट डिलीट करायचे?',
    'Your account will be deactivated and you will be signed out. Existing business records will be preserved for audit purposes.':
        'तुमचे अकाउंट बंद केले जाईल आणि तुम्ही लॉगआउट व्हाल. जुने व्यवहाराचे रेकॉर्ड तपासणीसाठी जपून ठेवले जातील.',
    'Current password': 'सध्याचा पासवर्ड',

    // Admin notifications
    'Platform alerts & operational notices': 'अॅपच्या महत्त्वाच्या सूचना आणि अपडेट्स',
    'Mark all as read': 'सर्व वाचले म्हणून खूण करा',
    'Search notifications': 'सूचना शोधा',
    'Unread': 'न वाचलेले',
    'Trades': 'सौदे',

    // Pop-ups (AppSnackbar)
    'OK': 'ठीक आहे',
    'Something went wrong': 'काहीतरी चुकले',
    'Please wait': 'थोडा थांबा',
    'Something went wrong. Please try again.': 'काहीतरी चुकले. पुन्हा प्रयत्न करा.',
    'Please enter your current password.': 'कृपया तुमचा सध्याचा पासवर्ड टाका.',
    'Could not open link': 'लिंक उघडता आली नाही',
  };

  static const Map<String, String> gu = {
    // Admin Tour
    'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.':
        'એડમિન ડેશબોર્ડમાં બધું ક્યાં છે તે જોવા માટે ૩૦ સેકન્ડનો ઝડપી ટૂર લો.',
    'Admin Menu': 'એડમિન મેનૂ',
    'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.':
        'યુઝર્સ, ઑફર્સ, બ્રોકરેજ બિલ, રિપોર્ટ્સ, રોલ્સ અને બ્રાન્ચ સેટિંગ્સ જોવા સાઇડ ડ્રોઅર ખોલો.',
    'Switch App Language': 'એપની ભાષા બદલો',
    'Switch between English, Hindi, Marathi, and Gujarati at any time.':
        'કોઈપણ સમયે અંગ્રેજી, હિન્દી, મરાઠી અને ગુજરાતી વચ્ચે બદલો.',
    'Platform Overview': 'પ્લેટફોર્મ ઝાંખી',
    'Monitor total users, active companies, live offers, and pending approvals at a glance.':
        'કુલ યુઝર્સ, સક્રિય કંપનીઓ, લાઇવ ઑફર્સ અને બાકી મંજૂરીઓ એક નજરમાં જુઓ.',
    'Quick Actions & Modules': 'ઝડપી ક્રિયાઓ અને મોડ્યુલ્સ',
    'View recent platform activity, approvals, and admin actions.':
        'તાજેતરની પ્લેટફોર્મ પ્રવૃત્તિ, મંજૂરીઓ અને એડમિન ક્રિયાઓ જુઓ.',
    'Jump straight to key admin workflows like KYC review, offers, delivery challans, and bills.':
        'KYC સમીક્ષા, ઑફર્સ, ડિલિવરી ચલણ અને બિલ જેવા મુખ્ય કાર્યો પર સીધા જાઓ.',
    'Admin Notifications': 'એડમિન સૂચનાઓ',
    'Stay updated on new registrations, deal approvals, and dispatch alerts.':
        'નવી નોંધણી, ડીલ મંજૂરી અને ડિસ્પેચ એલર્ટ વિશે અપડેટ રહો.',

    // Admin Dashboard & Core Modules
    'Admin Dashboard': 'એડમિન ડેશબોર્ડ',
    'User Management': 'યુઝર મેનેજમેન્ટ',
    'Registered Companies': 'નોંધાયેલ કંપનીઓ',
    'Brokerage Bills': 'બ્રોકરેજ બિલ',
    'Branch Reports': 'બ્રાન્ચ રિપોર્ટ્સ',
    'Branch Settings': 'બ્રાન્ચ સેટિંગ્સ',
    'Permissions Matrix': 'પરવાનગી મેટ્રિક્સ',
    'Roles & Access': 'રોલ્સ અને એક્સેસ',
    'Category Master': 'કેટેગરી માસ્ટર',
    'Category Requests': 'કેટેગરી વિનંતીઓ',
    'Complaints': 'ફરિયાદો',
    'Transport Bids': 'ટ્રાન્સપોર્ટ બોલી',
    'Admin Panel': 'એડમિન પેનલ',
    'Pending Approvals': 'બાકી મંજૂરીઓ',
    'Live Offers': 'લાઇવ ઑફર્સ',
    'Active Companies': 'સક્રિય કંપનીઓ',
    'Total Users': 'કુલ યુઝર્સ',
    'Unable to load dashboard': 'ડેશબોર્ડ લોડ કરવામાં અસમર્થ',
    'Trading KPIs': 'ટ્રેડिंग KPIs',
    'Open navigation menu': 'નેવિગેશન મેનૂ ખોલો',
    'Search pages and users': 'પેજ અને યુઝર્સ શોધો',
    'Watch the Admin Dashboard walkthrough again':
        'એડમિન ડેશબોર્ડ વૉકથ્રૂ ફરીથી જુઓ',
    'Branch analytics, GTV & fulfillment metrics':
        'બ્રાન્ચ એનાલિટિક્સ, GTV અને પૂર્ણતા મેટ્રિક્સ',
    'Configure enterprise cross-branch permissions':
        'એન્ટરપ્રાઇઝ ક્રોસ-બ્રાન્ચ પરવાનગીઓ ગોઠવો',
    'Global role-based access control rules':
        'ગ્લોબલ રોલ-આધારિત એક્સેસ નિયમો',

    // Admin drawer menu
    'MASTERS': 'માસ્ટર લિસ્ટ',
    'Salesman': 'સેલ્સમેન',
    'User KYCs': 'યુઝર KYC',
    'Sub-Category Master': 'સબ-કેટેગરી લિસ્ટ',
    'Brand Master': 'બ્રાન્ડ લિસ્ટ',
    'Product Tags': 'પ્રોડક્ટ ટૅગ',
    'User Tags': 'યુઝર ટૅગ',
    'Registered Drivers': 'રજિસ્ટર્ડ ડ્રાઇવર',
    'Registered Vehicles': 'રજિસ્ટર્ડ ગાડીઓ',
    'Create Offer': 'ઑફર બનાવો',
    'Buyer Requirements': 'ખરીદનારની જરૂરિયાતો',
    'Offer Images': 'ઑફર ફોટા',
    'Offer Video': 'ઑફર વિડિયો',
    'Branch Requests': 'બ્રાન્ચ વિનંતીઓ',
    'Branch Master': 'બ્રાન્ચ લિસ્ટ',
    'Create Challan': 'ચલણ બનાવો',
    'ACCOUNTING': 'હિસાબ',
    'Billing Companies': 'બિલિંગ કંપનીઓ',
    'REPORTS & ANALYTICS': 'રિપોર્ટ અને આંકડા',
    'Policy Pages': 'પૉલિસી પેજ',
    'Permissions': 'પરવાનગીઓ',
    'Failed to load menu.\n@error': 'મેનુ લોડ ન થયું.\n@error',

    // Settings
    'You are in the @panel panel': 'તમે હાલ @panel પેનલમાં છો',
    'Click Open to view the official @title in your browser:':
        '@title જોવા માટે "ખોલો" દબાવો, તે બ્રાઉઝરમાં ખુલશે:',
    'Open link': 'ખોલો',
    'Delete account?': 'એકાઉન્ટ ડિલીટ કરવું છે?',
    'Your account will be deactivated and you will be signed out. Existing business records will be preserved for audit purposes.':
        'તમારું એકાઉન્ટ બંધ થઈ જશે અને તમે લૉગઆઉટ થઈ જશો. જૂના વેપારના રેકોર્ડ તપાસ માટે સાચવી રાખવામાં આવશે.',
    'Current password': 'હાલનો પાસવર્ડ',

    // Admin notifications
    'Platform alerts & operational notices': 'ઍપની જરૂરી સૂચનાઓ અને અપડેટ્સ',
    'Mark all as read': 'બધા વાંચેલા કરો',
    'Search notifications': 'સૂચનાઓ શોધો',
    'Unread': 'વાંચ્યા વગરના',
    'Trades': 'સોદા',

    // Pop-ups (AppSnackbar)
    'OK': 'ઠીક છે',
    'Something went wrong': 'કંઈક ગડબડ થઈ',
    'Please wait': 'થોડી રાહ જુઓ',
    'Something went wrong. Please try again.': 'કંઈક ગડબડ થઈ. ફરી પ્રયાસ કરો.',
    'Please enter your current password.': 'કૃપા કરીને તમારો હાલનો પાસવર્ડ નાખો.',
    'Could not open link': 'લિંક ખૂલી નહીં',
  };
}
