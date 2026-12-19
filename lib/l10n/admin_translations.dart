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

    // Status words (trStatus)
    'Suspended': 'Suspended',
    'Issued': 'Issued',
    'Accepted': 'Accepted',
    'Partial': 'Partial',
  };

  static const Map<String, String> hi = {
    // Admin Tour
    'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.':
        'एडमिन डैशबोर्ड में कौन-सी चीज़ कहाँ है, 30 सेकंड में देख लें।',
    'Admin Menu': 'एडमिन मेनू',
    'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.':
        'यूज़र, ऑफ़र, ब्रोकरेज बिल, रिपोर्ट, रोल और ब्रांच सेटिंग्स के लिए साइड मेनू खोलें।',
    'Switch App Language': 'ऐप की भाषा बदलें',
    'Switch between English, Hindi, Marathi, and Gujarati at any time.':
        'कभी भी अंग्रेज़ी, हिंदी, मराठी या गुजराती चुनें।',
    'Platform Overview': 'कुल जानकारी',
    'Monitor total users, active companies, live offers, and pending approvals at a glance.':
        'कुल यूज़र, चालू कंपनियाँ, चालू ऑफ़र और बाकी मंज़ूरियाँ एक नज़र में देखें।',
    'Quick Actions & Modules': 'झटपट काम और सेक्शन',
    'View recent platform activity, approvals, and admin actions.':
        'हाल में क्या हुआ, मंज़ूरियाँ और एडमिन के काम देखें।',
    'Jump straight to key admin workflows like KYC review, offers, delivery challans, and bills.':
        'KYC जाँच, ऑफ़र, डिलीवरी चालान और बिल जैसे ज़रूरी काम सीधे खोलें।',
    'Admin Notifications': 'एडमिन सूचनाएं',
    'Stay updated on new registrations, deal approvals, and dispatch alerts.':
        'नए रजिस्ट्रेशन, सौदे की मंज़ूरी और माल रवाना होने की ख़बर पाते रहें।',

    // Admin Dashboard & Core Modules
    'Admin Dashboard': 'एडमिन डैशबोर्ड',
    'User Management': 'यूज़र मैनेजमेंट',
    'Registered Companies': 'रजिस्टर्ड कंपनियाँ',
    'Brokerage Bills': 'ब्रोकरेज बिल',
    'Branch Reports': 'ब्रांच रिपोर्ट',
    'Branch Settings': 'ब्रांच सेटिंग्स',
    'Permissions Matrix': 'परमिशन टेबल',
    'Roles & Access': 'रोल और एक्सेस',
    'Category Master': 'कैटेगरी लिस्ट',
    'Category Requests': 'कैटेगरी रिक्वेस्ट',
    'Complaints': 'शिकायतें',
    'Transport Bids': 'ट्रांसपोर्ट बोलियाँ',
    'Admin Panel': 'एडमिन पैनल',
    'Pending Approvals': 'मंज़ूरी बाकी',
    'Live Offers': 'चालू ऑफ़र',
    'Active Companies': 'चालू कंपनियाँ',
    'Total Users': 'कुल यूज़र',
    'Unable to load dashboard': 'डैशबोर्ड लोड नहीं हो पाया',
    'Trading KPIs': 'कारोबार के आंकड़े',
    'Open navigation menu': 'मेनू खोलें',
    'Search pages and users': 'पेज और यूज़र खोजें',
    'Watch the Admin Dashboard walkthrough again':
        'एडमिन डैशबोर्ड की जानकारी फिर से देखें',
    'Branch analytics, GTV & fulfillment metrics':
        'ब्रांच के आंकड़े, GTV और माल पूरा होने की जानकारी',
    'Configure enterprise cross-branch permissions':
        'सभी ब्रांच की परमिशन सेट करें',
    'Global role-based access control rules':
        'किस रोल को क्या दिखेगा और क्या कर सकेगा, इसके नियम',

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

    // Status words (trStatus)
    'Suspended': 'सस्पेंड',
    'Issued': 'जारी',
    'Accepted': 'मान लिया',
    'Partial': 'अधूरा',
  };

  static const Map<String, String> mr = {
    // Admin Tour
    'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.':
        'अॅडमिन डॅशबोर्डवर काय कुठे आहे, ३० सेकंदात पाहून घ्या.',
    'Admin Menu': 'अॅडमिन मेनू',
    'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.':
        'युझर, ऑफर, ब्रोकरेज बिले, रिपोर्ट, रोल आणि ब्रँच सेटिंग्जसाठी बाजूचा मेनू उघडा.',
    'Switch App Language': 'अॅपची भाषा बदला',
    'Switch between English, Hindi, Marathi, and Gujarati at any time.':
        'कधीही इंग्रजी, हिंदी, मराठी किंवा गुजराती निवडा.',
    'Platform Overview': 'एकूण माहिती',
    'Monitor total users, active companies, live offers, and pending approvals at a glance.':
        'एकूण युझर, चालू कंपन्या, चालू ऑफर आणि बाकी मंजुरी एका नजरेत पहा.',
    'Quick Actions & Modules': 'झटपट कामे आणि विभाग',
    'View recent platform activity, approvals, and admin actions.':
        'अलीकडे काय झाले, मंजुरी आणि अॅडमिनची कामे पहा.',
    'Jump straight to key admin workflows like KYC review, offers, delivery challans, and bills.':
        'KYC तपासणी, ऑफर, डिलिव्हरी चलन आणि बिले ही महत्त्वाची कामे थेट उघडा.',
    'Admin Notifications': 'अॅडमिन सूचना',
    'Stay updated on new registrations, deal approvals, and dispatch alerts.':
        'नवीन नोंदणी, सौद्यांची मंजुरी आणि माल रवाना झाल्याची माहिती मिळवत रहा.',

    // Admin Dashboard & Core Modules
    'Admin Dashboard': 'अॅडमिन डॅशबोर्ड',
    'User Management': 'युझर व्यवस्थापन',
    'Registered Companies': 'नोंदणी झालेल्या कंपन्या',
    'Brokerage Bills': 'ब्रोकरेज बिले',
    'Branch Reports': 'ब्रँच रिपोर्ट',
    'Branch Settings': 'ब्रँच सेटिंग्ज',
    'Permissions Matrix': 'परवानगी तक्ता',
    'Roles & Access': 'रोल आणि अॅक्सेस',
    'Category Master': 'कॅटेगरी यादी',
    'Category Requests': 'कॅटेगरी विनंत्या',
    'Complaints': 'तक्रारी',
    'Transport Bids': 'ट्रान्सपोर्ट बोली',
    'Admin Panel': 'अॅडमिन पॅनेल',
    'Pending Approvals': 'मंजुरी बाकी',
    'Live Offers': 'चालू ऑफर',
    'Active Companies': 'चालू कंपन्या',
    'Total Users': 'एकूण युझर',
    'Unable to load dashboard': 'डॅशबोर्ड लोड झाला नाही',
    'Trading KPIs': 'व्यवहाराची आकडेवारी',
    'Open navigation menu': 'मेनू उघडा',
    'Search pages and users': 'पेज आणि युझर शोधा',
    'Watch the Admin Dashboard walkthrough again':
        'अॅडमिन डॅशबोर्डची माहिती पुन्हा पहा',
    'Branch analytics, GTV & fulfillment metrics':
        'ब्रँचची आकडेवारी, GTV आणि माल पूर्ण झाल्याची माहिती',
    'Configure enterprise cross-branch permissions':
        'सर्व ब्रँचच्या परवानग्या सेट करा',
    'Global role-based access control rules':
        'कोणत्या रोलला काय दिसेल आणि काय करता येईल याचे नियम',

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

    // Status words (trStatus)
    'Suspended': 'सस्पेंड',
    'Issued': 'जारी केले',
    'Accepted': 'मान्य केले',
    'Partial': 'अर्धवट',
  };

  static const Map<String, String> gu = {
    // Admin Tour
    'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.':
        'એડમિન ડેશબોર્ડમાં શું ક્યાં છે, ૩૦ સેકન્ડમાં જોઈ લો.',
    'Admin Menu': 'એડમિન મેનુ',
    'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.':
        'યુઝર, ઑફર, બ્રોકરેજ બિલ, રિપોર્ટ, રોલ અને બ્રાન્ચ સેટિંગ્સ માટે બાજુનું મેનુ ખોલો.',
    'Switch App Language': 'એપની ભાષા બદલો',
    'Switch between English, Hindi, Marathi, and Gujarati at any time.':
        'ગમે ત્યારે અંગ્રેજી, હિન્દી, મરાઠી કે ગુજરાતી પસંદ કરો.',
    'Platform Overview': 'કુલ માહિતી',
    'Monitor total users, active companies, live offers, and pending approvals at a glance.':
        'કુલ યુઝર, ચાલુ કંપનીઓ, ચાલુ ઑફર અને બાકી મંજૂરી એક નજરમાં જુઓ.',
    'Quick Actions & Modules': 'ઝટપટ કામ અને વિભાગ',
    'View recent platform activity, approvals, and admin actions.':
        'તાજેતરમાં શું થયું, મંજૂરીઓ અને એડમિનનાં કામ જુઓ.',
    'Jump straight to key admin workflows like KYC review, offers, delivery challans, and bills.':
        'KYC તપાસ, ઑફર, ડિલિવરી ચલણ અને બિલ જેવાં જરૂરી કામ સીધાં ખોલો.',
    'Admin Notifications': 'એડમિન સૂચનાઓ',
    'Stay updated on new registrations, deal approvals, and dispatch alerts.':
        'નવા રજિસ્ટ્રેશન, સોદાની મંજૂરી અને માલ રવાના થયાની જાણ મેળવતા રહો.',

    // Admin Dashboard & Core Modules
    'Admin Dashboard': 'એડમિન ડેશબોર્ડ',
    'User Management': 'યુઝર મેનેજમેન્ટ',
    'Registered Companies': 'રજિસ્ટર્ડ કંપનીઓ',
    'Brokerage Bills': 'બ્રોકરેજ બિલ',
    'Branch Reports': 'બ્રાન્ચ રિપોર્ટ',
    'Branch Settings': 'બ્રાન્ચ સેટિંગ્સ',
    'Permissions Matrix': 'પરવાનગી ટેબલ',
    'Roles & Access': 'રોલ અને એક્સેસ',
    'Category Master': 'કેટેગરી લિસ્ટ',
    'Category Requests': 'કેટેગરી વિનંતીઓ',
    'Complaints': 'ફરિયાદો',
    'Transport Bids': 'ટ્રાન્સપોર્ટ બોલી',
    'Admin Panel': 'એડમિન પેનલ',
    'Pending Approvals': 'મંજૂરી બાકી',
    'Live Offers': 'ચાલુ ઑફર',
    'Active Companies': 'ચાલુ કંપનીઓ',
    'Total Users': 'કુલ યુઝર',
    'Unable to load dashboard': 'ડેશબોર્ડ લોડ ન થયું',
    'Trading KPIs': 'વેપારના આંકડા',
    'Open navigation menu': 'મેનુ ખોલો',
    'Search pages and users': 'પેજ અને યુઝર શોધો',
    'Watch the Admin Dashboard walkthrough again':
        'એડમિન ડેશબોર્ડની માહિતી ફરી જુઓ',
    'Branch analytics, GTV & fulfillment metrics':
        'બ્રાન્ચના આંકડા, GTV અને માલ પૂરો થયાની માહિતી',
    'Configure enterprise cross-branch permissions':
        'બધી બ્રાન્ચની પરવાનગી સેટ કરો',
    'Global role-based access control rules':
        'કયા રોલને શું દેખાશે અને શું કરી શકશે તેના નિયમો',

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

    // Status words (trStatus)
    'Suspended': 'સસ્પેન્ડ',
    'Issued': 'જારી કરેલ',
    'Accepted': 'સ્વીકાર્યું',
    'Partial': 'અધૂરું',
  };
}
