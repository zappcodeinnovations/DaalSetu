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

    // Task 5: Admin dashboard
    '@count Buyers': '@count Buyers',
    '@count Total Users': '@count Total Users',
    '@count pending': '@count pending',
    '@seller to @buyer': '@seller to @buyer',
    '@value% On-Time': '@value% On-Time',
    '@value% Share': '@value% Share',
    'Active Buyers': 'Active Buyers',
    'Active Sellers': 'Active Sellers',
    'Active Sub-Admins': 'Active Sub-Admins',
    'Active Transporters': 'Active Transporters',
    'Active pulses, grains & graded items on the board':
        'Active pulses, grains & graded items on the board',
    'Admin @admin, @contracts contracts, @sellers sellers, @buyers buyers':
        'Admin @admin, @contracts contracts, @sellers sellers, @buyers buyers',
    'Admins active: @count': 'Admins active: @count',
    'Aging analysis & cashflow health': 'Aging analysis & cashflow health',
    'At-Risk Financial Volume': 'At-Risk Financial Volume',
    'Average Brokerage Rate': 'Average Brokerage Rate',
    'Average Transit Time': 'Average Transit Time',
    'Average turnaround from offer placement to contract signature':
        'Average turnaround from offer placement to contract signature',
    'Avg Time to Contract (TTC)': 'Avg Time to Contract (TTC)',
    'Avg brokerage: @value%': 'Avg brokerage: @value%',
    'Avg time-to-close: @value days': 'Avg time-to-close: @value days',
    'Avg transit: @value days': 'Avg transit: @value days',
    'B2B trading contracts currently open or in-progress':
        'B2B trading contracts currently open or in-progress',
    'Branch performance': 'Branch performance',
    'Branches': 'Branches',
    'Breakdown will appear as trading activity is recorded.':
        'Breakdown will appear as trading activity is recorded.',
    'Brokerage Earned (MTD)': 'Brokerage Earned (MTD)',
    'Buyers @count': 'Buyers @count',
    'Capacity utilized: @value%': 'Capacity utilized: @value%',
    'Cashflow Active': 'Cashflow Active',
    'Clear search': 'Clear search',
    'Commodities listed: @count': 'Commodities listed: @count',
    'Company regional branches & trading mandi desks':
        'Company regional branches & trading mandi desks',
    'Could not load your branches.': 'Could not load your branches.',
    'Deals': 'Deals',
    'Deals in Negotiation': 'Deals in Negotiation',
    'Final Deals Closed (MTD)': 'Final Deals Closed (MTD)',
    'Finalized deals (MTD): @count': 'Finalized deals (MTD): @count',
    'Finalized deals: @count': 'Finalized deals: @count',
    'Fleet Capacity Utilized': 'Fleet Capacity Utilized',
    'Fully signed and verified deals this month': 'Fully signed and verified deals this month',
    'GTV & Deals Trend': 'GTV & Deals Trend',
    'Gross Trade Value & Deals': 'Gross Trade Value & Deals',
    'Gross Trade Value (GTV MTD)': 'Gross Trade Value (GTV MTD)',
    'Gross Trade Value (MTD)': 'Gross Trade Value (MTD)',
    'Gross trade value and deal volume trends will appear here.':
        'Gross trade value and deal volume trends will appear here.',
    'Growth, last 6 months': 'Growth, last 6 months',
    'Highest GTV': 'Highest GTV',
    'Highest volume trading partners': 'Highest volume trading partners',
    'In negotiation: @count': 'In negotiation: @count',
    'Key Performance Indicators': 'Key Performance Indicators',
    'Listed Commodity SKUs': 'Listed Commodity SKUs',
    'Live counter-offers between buyers and sellers':
        'Live counter-offers between buyers and sellers',
    'Mean transit duration between dispatch and warehouse receipt':
        'Mean transit duration between dispatch and warehouse receipt',
    'Most contracts': 'Most contracts',
    'Name A to Z': 'Name A to Z',
    'No buyer trade data available': 'No buyer trade data available',
    'No data available': 'No data available',
    'No deals in negotiation': 'No deals in negotiation',
    'No payment data available': 'No payment data available',
    'No trade trend data available': 'No trade trend data available',
    'No transporter SLA data available': 'No transporter SLA data available',
    'No transporter SLA data recorded': 'No transporter SLA data recorded',
    'No user distribution data available': 'No user distribution data available',
    'On-Time Delivery (OTD %)': 'On-Time Delivery (OTD %)',
    'On-time Delivery %': 'On-time Delivery %',
    'On-time delivery performance': 'On-time delivery performance',
    'On-time delivery performance will appear here.':
        'On-time delivery performance will appear here.',
    'On-time delivery: @value%': 'On-time delivery: @value%',
    'Operating Branches': 'Operating Branches',
    'Overview KPIs & Metrics': 'Overview KPIs & Metrics',
    'Parties with settlement delays beyond SLA terms':
        'Parties with settlement delays beyond SLA terms',
    'Payments & Receivables': 'Payments & Receivables',
    'Payments Overdue': 'Payments Overdue',
    'Pending Dispatches': 'Pending Dispatches',
    'Percentage of contracted transport tonnage utilized':
        'Percentage of contracted transport tonnage utilized',
    'Percentage of shipments delivered within scheduled SLA':
        'Percentage of shipments delivered within scheduled SLA',
    'Platform brokerage revenue earned MTD': 'Platform brokerage revenue earned MTD',
    'Platform overview': 'Platform overview',
    'Procurement entities, distributors & FMCG buyers':
        'Procurement entities, distributors & FMCG buyers',
    'Real-time operational & business health metrics':
        'Real-time operational & business health metrics',
    'Rec: ₹@receivedk  |  Out: ₹@outstandingk': 'Rec: ₹@receivedk  |  Out: ₹@outstandingk',
    'Received and outstanding payments will appear here.':
        'Received and outstanding payments will appear here.',
    'Recent contracts': 'Recent contracts',
    'Registered users by role will appear here.': 'Registered users by role will appear here.',
    'SLA Target: 90%': 'SLA Target: 90%',
    'Search branch or admin': 'Search branch or admin',
    'Select Time Period': 'Select Time Period',
    'Sellers @count': 'Sellers @count',
    'Shipments awaiting truck loading or delivery challan release':
        'Shipments awaiting truck loading or delivery challan release',
    'Sort': 'Sort',
    'Sort branches': 'Sort branches',
    'Stakeholder Ecosystem': 'Stakeholder Ecosystem',
    'Team members with operational role privileges':
        'Team members with operational role privileges',
    'Top Buyers (GTV)': 'Top Buyers (GTV)',
    'Top purchasing buyers will appear here once deals close.':
        'Top purchasing buyers will appear here once deals close.',
    'Total Pending / Aging': 'Total Pending / Aging',
    'Total Settled / Received': 'Total Settled / Received',
    'Total deal value currently flag-marked for delayed payment':
        'Total deal value currently flag-marked for delayed payment',
    'Total turnover across executed deals this month':
        'Total turnover across executed deals this month',
    'Transporter SLA': 'Transporter SLA',
    'Updated @time': 'Updated @time',
    'User Distribution': 'User Distribution',
    'User distribution by trading role': 'User distribution by trading role',
    'Verified agro-processors, millers & stockists trading actively':
        'Verified agro-processors, millers & stockists trading actively',
    'Vetted freight operators and logistics fleet partners':
        'Vetted freight operators and logistics fleet partners',
    'Waiting for approval': 'Waiting for approval',
    'Weighted commission yield per quintal traded': 'Weighted commission yield per quintal traded',
    '₹ at risk: ₹@valueL': '₹ at risk: ₹@valueL',
    'Trading & Finance': 'Trading & Finance',
    'Logistics': 'Logistics',
    'Network': 'Network',
    'Contracts & Deals': 'Contracts & Deals',
    'Logistics & Operations': 'Logistics & Operations',
    'Network & Ecosystem': 'Network & Ecosystem',

    // Task 5: KPI card actions
    'View Contracts': 'View Contracts',
    'View Brokerage Bills': 'View Brokerage Bills',
    'View All Contracts': 'View All Contracts',
    'View Delivery Challans': 'View Delivery Challans',
    'View Contract History': 'View Contract History',
    'View Deals in Negotiation': 'View Deals in Negotiation',
    'Branch Performance': 'Branch Performance',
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

    // Task 5: Admin dashboard
    '@count Buyers': '@count खरीदार',
    '@count Total Users': 'कुल @count यूज़र',
    '@count pending': '@count बाकी',
    '@seller to @buyer': '@seller से @buyer',
    '@value% On-Time': '@value% समय पर',
    '@value% Share': '@value% हिस्सा',
    'Active Buyers': 'चालू खरीदार',
    'Active Sellers': 'चालू विक्रेता',
    'Active Sub-Admins': 'चालू सब-एडमिन',
    'Active Transporters': 'चालू ट्रांसपोर्टर',
    'Active pulses, grains & graded items on the board':
        'बोर्ड पर चालू दालें, अनाज और ग्रेड वाला माल',
    'Admin @admin, @contracts contracts, @sellers sellers, @buyers buyers':
        'एडमिन @admin, @contracts कॉन्ट्रैक्ट, @sellers विक्रेता, @buyers खरीदार',
    'Admins active: @count': 'चालू एडमिन: @count',
    'Aging analysis & cashflow health': 'कितने दिन से पैसा बाकी है और नकदी की हालत',
    'At-Risk Financial Volume': 'अटकी हुई रकम',
    'Average Brokerage Rate': 'औसत ब्रोकरेज दर',
    'Average Transit Time': 'रास्ते में लगने वाला औसत समय',
    'Average turnaround from offer placement to contract signature':
        'ऑफ़र डालने से कॉन्ट्रैक्ट साइन होने तक का औसत समय',
    'Avg Time to Contract (TTC)': 'कॉन्ट्रैक्ट तक औसत समय',
    'Avg brokerage: @value%': 'औसत ब्रोकरेज: @value%',
    'Avg time-to-close: @value days': 'सौदा पूरा होने में औसत: @value दिन',
    'Avg transit: @value days': 'रास्ते में औसत: @value दिन',
    'B2B trading contracts currently open or in-progress': 'अभी चल रहे व्यापार कॉन्ट्रैक्ट',
    'Branch performance': 'ब्रांच का प्रदर्शन',
    'Branches': 'ब्रांच',
    'Breakdown will appear as trading activity is recorded.':
        'सौदे होने पर यहाँ पूरा ब्योरा दिखेगा।',
    'Brokerage Earned (MTD)': 'इस महीने की ब्रोकरेज कमाई',
    'Buyers @count': 'खरीदार @count',
    'Capacity utilized: @value%': 'गाड़ियों की क्षमता इस्तेमाल: @value%',
    'Cashflow Active': 'नकदी चालू',
    'Clear search': 'खोज हटाएं',
    'Commodities listed: @count': 'लिस्ट किया माल: @count',
    'Company regional branches & trading mandi desks': 'कंपनी की इलाके वाली ब्रांच और मंडी डेस्क',
    'Could not load your branches.': 'आपकी ब्रांच लोड नहीं हो पाईं।',
    'Deals': 'सौदे',
    'Deals in Negotiation': 'भाव-ताव वाले सौदे',
    'Final Deals Closed (MTD)': 'इस महीने पक्के हुए सौदे',
    'Finalized deals (MTD): @count': 'इस महीने पक्के सौदे: @count',
    'Finalized deals: @count': 'पक्के सौदे: @count',
    'Fleet Capacity Utilized': 'गाड़ियों की क्षमता इस्तेमाल',
    'Fully signed and verified deals this month': 'इस महीने साइन और जाँचे हुए सौदे',
    'GTV & Deals Trend': 'GTV और सौदों का रुझान',
    'Gross Trade Value & Deals': 'कुल व्यापार रकम और सौदे',
    'Gross Trade Value (GTV MTD)': 'इस महीने की कुल व्यापार रकम (GTV)',
    'Gross Trade Value (MTD)': 'इस महीने की कुल व्यापार रकम',
    'Gross trade value and deal volume trends will appear here.':
        'कुल व्यापार रकम और सौदों का रुझान यहाँ दिखेगा।',
    'Growth, last 6 months': 'पिछले 6 महीने की बढ़त',
    'Highest GTV': 'सबसे ज़्यादा GTV',
    'Highest volume trading partners': 'सबसे ज़्यादा माल लेने वाले',
    'In negotiation: @count': 'भाव-ताव में: @count',
    'Key Performance Indicators': 'मुख्य आंकड़े',
    'Listed Commodity SKUs': 'लिस्ट किया माल',
    'Live counter-offers between buyers and sellers': 'खरीदार और विक्रेता के बीच चल रहा भाव-ताव',
    'Mean transit duration between dispatch and warehouse receipt':
        'माल रवाना होने से गोदाम पहुँचने तक का औसत समय',
    'Most contracts': 'सबसे ज़्यादा कॉन्ट्रैक्ट',
    'Name A to Z': 'नाम A से Z',
    'No buyer trade data available': 'खरीदार के सौदों का डेटा नहीं है',
    'No data available': 'डेटा नहीं है',
    'No deals in negotiation': 'भाव-ताव वाला कोई सौदा नहीं',
    'No payment data available': 'पेमेंट का डेटा नहीं है',
    'No trade trend data available': 'व्यापार के रुझान का डेटा नहीं है',
    'No transporter SLA data available': 'ट्रांसपोर्टर की समय पर डिलीवरी का डेटा नहीं है',
    'No transporter SLA data recorded': 'ट्रांसपोर्टर की समय पर डिलीवरी का डेटा दर्ज नहीं',
    'No user distribution data available': 'यूज़र बँटवारे का डेटा नहीं है',
    'On-Time Delivery (OTD %)': 'समय पर डिलीवरी (%)',
    'On-time Delivery %': 'समय पर डिलीवरी %',
    'On-time delivery performance': 'समय पर डिलीवरी का हाल',
    'On-time delivery performance will appear here.': 'समय पर डिलीवरी का हाल यहाँ दिखेगा।',
    'On-time delivery: @value%': 'समय पर डिलीवरी: @value%',
    'Operating Branches': 'चालू ब्रांच',
    'Overview KPIs & Metrics': 'सभी मुख्य आंकड़े',
    'Parties with settlement delays beyond SLA terms':
        'तय समय के बाद भी पेमेंट न करने वाली पार्टियाँ',
    'Payments & Receivables': 'पेमेंट और लेनदारी',
    'Payments Overdue': 'पेमेंट बकाया',
    'Pending Dispatches': 'रवाना होना बाकी',
    'Percentage of contracted transport tonnage utilized':
        'तय ट्रांसपोर्ट टन में से कितना इस्तेमाल हुआ (%)',
    'Percentage of shipments delivered within scheduled SLA': 'तय समय में पहुँचा माल (%)',
    'Platform brokerage revenue earned MTD': 'इस महीने कमाई गई ब्रोकरेज',
    'Platform overview': 'कुल जानकारी',
    'Procurement entities, distributors & FMCG buyers':
        'माल खरीदने वाली कंपनियाँ, डिस्ट्रीब्यूटर और FMCG खरीदार',
    'Real-time operational & business health metrics': 'कामकाज और कारोबार के ताज़ा आंकड़े',
    'Rec: ₹@receivedk  |  Out: ₹@outstandingk': 'मिला: ₹@receivedk  |  बाकी: ₹@outstandingk',
    'Received and outstanding payments will appear here.': 'मिला और बाकी पेमेंट यहाँ दिखेगा।',
    'Recent contracts': 'हाल के कॉन्ट्रैक्ट',
    'Registered users by role will appear here.': 'रोल के हिसाब से रजिस्टर्ड यूज़र यहाँ दिखेंगे।',
    'SLA Target: 90%': 'लक्ष्य: 90% समय पर',
    'Search branch or admin': 'ब्रांच या एडमिन खोजें',
    'Select Time Period': 'समय चुनें',
    'Sellers @count': 'विक्रेता @count',
    'Shipments awaiting truck loading or delivery challan release':
        'ट्रक लोडिंग या डिलीवरी चालान का इंतज़ार कर रहा माल',
    'Sort': 'क्रम',
    'Sort branches': 'ब्रांच का क्रम',
    'Stakeholder Ecosystem': 'सभी जुड़े लोग',
    'Team members with operational role privileges': 'काम करने के अधिकार वाले टीम मेंबर',
    'Top Buyers (GTV)': 'सबसे बड़े खरीदार (GTV)',
    'Top purchasing buyers will appear here once deals close.':
        'सौदे पक्के होने पर सबसे बड़े खरीदार यहाँ दिखेंगे।',
    'Total Pending / Aging': 'कुल बाकी',
    'Total Settled / Received': 'कुल मिला',
    'Total deal value currently flag-marked for delayed payment':
        'देर से पेमेंट वाले सौदों की कुल रकम',
    'Total turnover across executed deals this month': 'इस महीने पूरे हुए सौदों का कुल कारोबार',
    'Transporter SLA': 'ट्रांसपोर्टर की समय पर डिलीवरी',
    'Updated @time': 'अपडेट: @time',
    'User Distribution': 'यूज़र का बँटवारा',
    'User distribution by trading role': 'रोल के हिसाब से यूज़र',
    'Verified agro-processors, millers & stockists trading actively':
        'जाँचे हुए मिल वाले, प्रोसेसर और स्टॉकिस्ट जो अभी व्यापार कर रहे हैं',
    'Vetted freight operators and logistics fleet partners':
        'जाँचे हुए ट्रांसपोर्ट और गाड़ी वाले पार्टनर',
    'Waiting for approval': 'मंज़ूरी का इंतज़ार',
    'Weighted commission yield per quintal traded': 'हर क्विंटल पर औसत ब्रोकरेज',
    '₹ at risk: ₹@valueL': 'अटकी रकम: ₹@valueL',
    'Trading & Finance': 'व्यापार और पैसा',
    'Logistics': 'माल ढुलाई',
    'Network': 'नेटवर्क',
    'Contracts & Deals': 'कॉन्ट्रैक्ट और सौदे',
    'Logistics & Operations': 'माल ढुलाई और कामकाज',
    'Network & Ecosystem': 'नेटवर्क और जुड़े लोग',

    // Task 5: KPI card actions
    'View Contracts': 'कॉन्ट्रैक्ट देखें',
    'View Brokerage Bills': 'ब्रोकरेज बिल देखें',
    'View All Contracts': 'सभी कॉन्ट्रैक्ट देखें',
    'View Delivery Challans': 'डिलीवरी चालान देखें',
    'View Contract History': 'कॉन्ट्रैक्ट का इतिहास देखें',
    'View Deals in Negotiation': 'भाव-ताव वाले सौदे देखें',
    'Branch Performance': 'ब्रांच का प्रदर्शन',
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

    // Task 5: Admin dashboard
    '@count Buyers': '@count खरेदीदार',
    '@count Total Users': 'एकूण @count युझर',
    '@count pending': '@count बाकी',
    '@seller to @buyer': '@seller कडून @buyer',
    '@value% On-Time': '@value% वेळेवर',
    '@value% Share': '@value% वाटा',
    'Active Buyers': 'चालू खरेदीदार',
    'Active Sellers': 'चालू विक्रेते',
    'Active Sub-Admins': 'चालू सब-अॅडमिन',
    'Active Transporters': 'चालू ट्रान्सपोर्टर',
    'Active pulses, grains & graded items on the board':
        'बोर्डवरील चालू डाळी, धान्य आणि ग्रेडचा माल',
    'Admin @admin, @contracts contracts, @sellers sellers, @buyers buyers':
        'अॅडमिन @admin, @contracts कॉन्ट्रॅक्ट, @sellers विक्रेते, @buyers खरेदीदार',
    'Admins active: @count': 'चालू अॅडमिन: @count',
    'Aging analysis & cashflow health': 'किती दिवसांपासून पैसे बाकी आहेत आणि रोख स्थिती',
    'At-Risk Financial Volume': 'अडकलेली रक्कम',
    'Average Brokerage Rate': 'सरासरी ब्रोकरेज दर',
    'Average Transit Time': 'रस्त्यात लागणारा सरासरी वेळ',
    'Average turnaround from offer placement to contract signature':
        'ऑफर टाकल्यापासून कॉन्ट्रॅक्ट सही होईपर्यंतचा सरासरी वेळ',
    'Avg Time to Contract (TTC)': 'कॉन्ट्रॅक्टपर्यंत सरासरी वेळ',
    'Avg brokerage: @value%': 'सरासरी ब्रोकरेज: @value%',
    'Avg time-to-close: @value days': 'सौदा पूर्ण होण्यास सरासरी: @value दिवस',
    'Avg transit: @value days': 'रस्त्यात सरासरी: @value दिवस',
    'B2B trading contracts currently open or in-progress': 'सध्या चालू असलेले व्यापार कॉन्ट्रॅक्ट',
    'Branch performance': 'ब्रँचची कामगिरी',
    'Branches': 'ब्रँच',
    'Breakdown will appear as trading activity is recorded.':
        'सौदे झाल्यावर इथे पूर्ण तपशील दिसेल.',
    'Brokerage Earned (MTD)': 'या महिन्याची ब्रोकरेज कमाई',
    'Buyers @count': 'खरेदीदार @count',
    'Capacity utilized: @value%': 'गाड्यांची क्षमता वापर: @value%',
    'Cashflow Active': 'रोख चालू',
    'Clear search': 'शोध काढा',
    'Commodities listed: @count': 'यादीतील माल: @count',
    'Company regional branches & trading mandi desks': 'कंपनीच्या भागातील ब्रँच आणि मंडी डेस्क',
    'Could not load your branches.': 'तुमच्या ब्रँच लोड झाल्या नाहीत.',
    'Deals': 'सौदे',
    'Deals in Negotiation': 'भाव-ताव चालू असलेले सौदे',
    'Final Deals Closed (MTD)': 'या महिन्यात पक्के झालेले सौदे',
    'Finalized deals (MTD): @count': 'या महिन्यातील पक्के सौदे: @count',
    'Finalized deals: @count': 'पक्के सौदे: @count',
    'Fleet Capacity Utilized': 'गाड्यांची क्षमता वापर',
    'Fully signed and verified deals this month': 'या महिन्यात सही आणि तपासलेले सौदे',
    'GTV & Deals Trend': 'GTV आणि सौद्यांचा कल',
    'Gross Trade Value & Deals': 'एकूण व्यापार रक्कम आणि सौदे',
    'Gross Trade Value (GTV MTD)': 'या महिन्याची एकूण व्यापार रक्कम (GTV)',
    'Gross Trade Value (MTD)': 'या महिन्याची एकूण व्यापार रक्कम',
    'Gross trade value and deal volume trends will appear here.':
        'एकूण व्यापार रक्कम आणि सौद्यांचा कल इथे दिसेल.',
    'Growth, last 6 months': 'मागील ६ महिन्यांची वाढ',
    'Highest GTV': 'सर्वाधिक GTV',
    'Highest volume trading partners': 'सर्वाधिक माल घेणारे',
    'In negotiation: @count': 'भाव-ताव चालू: @count',
    'Key Performance Indicators': 'मुख्य आकडेवारी',
    'Listed Commodity SKUs': 'यादीतील माल',
    'Live counter-offers between buyers and sellers': 'खरेदीदार आणि विक्रेत्यांमधील चालू भाव-ताव',
    'Mean transit duration between dispatch and warehouse receipt':
        'माल रवाना झाल्यापासून गोदामात पोहोचेपर्यंतचा सरासरी वेळ',
    'Most contracts': 'सर्वाधिक कॉन्ट्रॅक्ट',
    'Name A to Z': 'नाव A ते Z',
    'No buyer trade data available': 'खरेदीदारांच्या सौद्यांचा डेटा नाही',
    'No data available': 'डेटा नाही',
    'No deals in negotiation': 'भाव-ताव चालू असलेला एकही सौदा नाही',
    'No payment data available': 'पेमेंटचा डेटा नाही',
    'No trade trend data available': 'व्यापाराच्या कलाचा डेटा नाही',
    'No transporter SLA data available': 'ट्रान्सपोर्टरच्या वेळेवर डिलिव्हरीचा डेटा नाही',
    'No transporter SLA data recorded': 'ट्रान्सपोर्टरच्या वेळेवर डिलिव्हरीची नोंद नाही',
    'No user distribution data available': 'युझर विभागणीचा डेटा नाही',
    'On-Time Delivery (OTD %)': 'वेळेवर डिलिव्हरी (%)',
    'On-time Delivery %': 'वेळेवर डिलिव्हरी %',
    'On-time delivery performance': 'वेळेवर डिलिव्हरीची स्थिती',
    'On-time delivery performance will appear here.': 'वेळेवर डिलिव्हरीची स्थिती इथे दिसेल.',
    'On-time delivery: @value%': 'वेळेवर डिलिव्हरी: @value%',
    'Operating Branches': 'चालू ब्रँच',
    'Overview KPIs & Metrics': 'सर्व मुख्य आकडेवारी',
    'Parties with settlement delays beyond SLA terms':
        'ठरलेल्या वेळेनंतरही पेमेंट न केलेल्या पार्ट्या',
    'Payments & Receivables': 'पेमेंट आणि येणे',
    'Payments Overdue': 'पेमेंट थकलेले',
    'Pending Dispatches': 'रवाना करणे बाकी',
    'Percentage of contracted transport tonnage utilized':
        'ठरलेल्या वाहतूक टनपैकी किती वापरले (%)',
    'Percentage of shipments delivered within scheduled SLA': 'ठरलेल्या वेळेत पोहोचलेला माल (%)',
    'Platform brokerage revenue earned MTD': 'या महिन्यात मिळालेली ब्रोकरेज',
    'Platform overview': 'एकूण माहिती',
    'Procurement entities, distributors & FMCG buyers':
        'माल खरेदी करणाऱ्या कंपन्या, डिस्ट्रिब्युटर आणि FMCG खरेदीदार',
    'Real-time operational & business health metrics': 'कामकाज आणि व्यवसायाची ताजी आकडेवारी',
    'Rec: ₹@receivedk  |  Out: ₹@outstandingk': 'मिळाले: ₹@receivedk  |  बाकी: ₹@outstandingk',
    'Received and outstanding payments will appear here.': 'मिळालेले आणि बाकी पेमेंट इथे दिसेल.',
    'Recent contracts': 'अलीकडील कॉन्ट्रॅक्ट',
    'Registered users by role will appear here.': 'रोलनुसार नोंदणी झालेले युझर इथे दिसतील.',
    'SLA Target: 90%': 'लक्ष्य: ९०% वेळेवर',
    'Search branch or admin': 'ब्रँच किंवा अॅडमिन शोधा',
    'Select Time Period': 'कालावधी निवडा',
    'Sellers @count': 'विक्रेते @count',
    'Shipments awaiting truck loading or delivery challan release':
        'ट्रक लोडिंग किंवा डिलिव्हरी चलनाची वाट पाहणारा माल',
    'Sort': 'क्रम',
    'Sort branches': 'ब्रँचचा क्रम',
    'Stakeholder Ecosystem': 'सर्व जोडलेले लोक',
    'Team members with operational role privileges': 'कामाचे अधिकार असलेले टीम मेंबर',
    'Top Buyers (GTV)': 'सर्वात मोठे खरेदीदार (GTV)',
    'Top purchasing buyers will appear here once deals close.':
        'सौदे पक्के झाल्यावर सर्वात मोठे खरेदीदार इथे दिसतील.',
    'Total Pending / Aging': 'एकूण बाकी',
    'Total Settled / Received': 'एकूण मिळाले',
    'Total deal value currently flag-marked for delayed payment':
        'उशिरा पेमेंट असलेल्या सौद्यांची एकूण रक्कम',
    'Total turnover across executed deals this month':
        'या महिन्यात पूर्ण झालेल्या सौद्यांची एकूण उलाढाल',
    'Transporter SLA': 'ट्रान्सपोर्टरची वेळेवर डिलिव्हरी',
    'Updated @time': 'अपडेट: @time',
    'User Distribution': 'युझर विभागणी',
    'User distribution by trading role': 'रोलनुसार युझर',
    'Verified agro-processors, millers & stockists trading actively':
        'तपासलेले मिलवाले, प्रोसेसर आणि स्टॉकिस्ट जे सध्या व्यापार करत आहेत',
    'Vetted freight operators and logistics fleet partners':
        'तपासलेले वाहतूक आणि गाडीवाले पार्टनर',
    'Waiting for approval': 'मंजुरीची वाट',
    'Weighted commission yield per quintal traded': 'प्रत्येक क्विंटलवर सरासरी ब्रोकरेज',
    '₹ at risk: ₹@valueL': 'अडकलेली रक्कम: ₹@valueL',
    'Trading & Finance': 'व्यापार आणि पैसा',
    'Logistics': 'वाहतूक',
    'Network': 'नेटवर्क',
    'Contracts & Deals': 'कॉन्ट्रॅक्ट आणि सौदे',
    'Logistics & Operations': 'वाहतूक आणि कामकाज',
    'Network & Ecosystem': 'नेटवर्क आणि जोडलेले लोक',

    // Task 5: KPI card actions
    'View Contracts': 'कॉन्ट्रॅक्ट पहा',
    'View Brokerage Bills': 'ब्रोकरेज बिले पहा',
    'View All Contracts': 'सर्व कॉन्ट्रॅक्ट पहा',
    'View Delivery Challans': 'डिलिव्हरी चलन पहा',
    'View Contract History': 'कॉन्ट्रॅक्टचा इतिहास पहा',
    'View Deals in Negotiation': 'भाव-ताव चालू सौदे पहा',
    'Branch Performance': 'ब्रँचची कामगिरी',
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

    // Task 5: Admin dashboard
    '@count Buyers': '@count ખરીદનાર',
    '@count Total Users': 'કુલ @count યુઝર',
    '@count pending': '@count બાકી',
    '@seller to @buyer': '@seller થી @buyer',
    '@value% On-Time': '@value% સમયસર',
    '@value% Share': '@value% હિસ્સો',
    'Active Buyers': 'ચાલુ ખરીદનાર',
    'Active Sellers': 'ચાલુ વેચનાર',
    'Active Sub-Admins': 'ચાલુ સબ-એડમિન',
    'Active Transporters': 'ચાલુ ટ્રાન્સપોર્ટર',
    'Active pulses, grains & graded items on the board':
        'બોર્ડ પર ચાલુ દાળ, અનાજ અને ગ્રેડવાળો માલ',
    'Admin @admin, @contracts contracts, @sellers sellers, @buyers buyers':
        'એડમિન @admin, @contracts કોન્ટ્રાક્ટ, @sellers વેચનાર, @buyers ખરીદનાર',
    'Admins active: @count': 'ચાલુ એડમિન: @count',
    'Aging analysis & cashflow health': 'કેટલા દિવસથી પૈસા બાકી છે અને રોકડની સ્થિતિ',
    'At-Risk Financial Volume': 'અટકેલી રકમ',
    'Average Brokerage Rate': 'સરેરાશ બ્રોકરેજ દર',
    'Average Transit Time': 'રસ્તામાં લાગતો સરેરાશ સમય',
    'Average turnaround from offer placement to contract signature':
        'ઑફર મૂકવાથી કોન્ટ્રાક્ટ સહી થાય ત્યાં સુધીનો સરેરાશ સમય',
    'Avg Time to Contract (TTC)': 'કોન્ટ્રાક્ટ સુધી સરેરાશ સમય',
    'Avg brokerage: @value%': 'સરેરાશ બ્રોકરેજ: @value%',
    'Avg time-to-close: @value days': 'સોદો પૂરો થવામાં સરેરાશ: @value દિવસ',
    'Avg transit: @value days': 'રસ્તામાં સરેરાશ: @value દિવસ',
    'B2B trading contracts currently open or in-progress': 'હાલ ચાલુ વેપાર કોન્ટ્રાક્ટ',
    'Branch performance': 'બ્રાન્ચનું પ્રદર્શન',
    'Branches': 'બ્રાન્ચ',
    'Breakdown will appear as trading activity is recorded.':
        'સોદા થયા પછી અહીં પૂરી વિગત દેખાશે.',
    'Brokerage Earned (MTD)': 'આ મહિનાની બ્રોકરેજ કમાણી',
    'Buyers @count': 'ખરીદનાર @count',
    'Capacity utilized: @value%': 'ગાડીઓની ક્ષમતા વપરાશ: @value%',
    'Cashflow Active': 'રોકડ ચાલુ',
    'Clear search': 'શોધ હટાવો',
    'Commodities listed: @count': 'લિસ્ટ કરેલો માલ: @count',
    'Company regional branches & trading mandi desks': 'કંપનીની વિસ્તારની બ્રાન્ચ અને મંડી ડેસ્ક',
    'Could not load your branches.': 'તમારી બ્રાન્ચ લોડ ન થઈ.',
    'Deals': 'સોદા',
    'Deals in Negotiation': 'ભાવતાલ ચાલુ સોદા',
    'Final Deals Closed (MTD)': 'આ મહિને પાકા થયેલા સોદા',
    'Finalized deals (MTD): @count': 'આ મહિનાના પાકા સોદા: @count',
    'Finalized deals: @count': 'પાકા સોદા: @count',
    'Fleet Capacity Utilized': 'ગાડીઓની ક્ષમતા વપરાશ',
    'Fully signed and verified deals this month': 'આ મહિને સહી અને તપાસેલા સોદા',
    'GTV & Deals Trend': 'GTV અને સોદાનો ટ્રેન્ડ',
    'Gross Trade Value & Deals': 'કુલ વેપાર રકમ અને સોદા',
    'Gross Trade Value (GTV MTD)': 'આ મહિનાની કુલ વેપાર રકમ (GTV)',
    'Gross Trade Value (MTD)': 'આ મહિનાની કુલ વેપાર રકમ',
    'Gross trade value and deal volume trends will appear here.':
        'કુલ વેપાર રકમ અને સોદાનો ટ્રેન્ડ અહીં દેખાશે.',
    'Growth, last 6 months': 'છેલ્લા ૬ મહિનાની વૃદ્ધિ',
    'Highest GTV': 'સૌથી વધુ GTV',
    'Highest volume trading partners': 'સૌથી વધુ માલ લેનારા',
    'In negotiation: @count': 'ભાવતાલમાં: @count',
    'Key Performance Indicators': 'મુખ્ય આંકડા',
    'Listed Commodity SKUs': 'લિસ્ટ કરેલો માલ',
    'Live counter-offers between buyers and sellers': 'ખરીદનાર અને વેચનાર વચ્ચે ચાલુ ભાવતાલ',
    'Mean transit duration between dispatch and warehouse receipt':
        'માલ રવાના થવાથી ગોદામ પહોંચે ત્યાં સુધીનો સરેરાશ સમય',
    'Most contracts': 'સૌથી વધુ કોન્ટ્રાક્ટ',
    'Name A to Z': 'નામ A થી Z',
    'No buyer trade data available': 'ખરીદનારના સોદાનો ડેટા નથી',
    'No data available': 'ડેટા નથી',
    'No deals in negotiation': 'ભાવતાલ ચાલુ હોય એવો કોઈ સોદો નથી',
    'No payment data available': 'પેમેન્ટનો ડેટા નથી',
    'No trade trend data available': 'વેપારના ટ્રેન્ડનો ડેટા નથી',
    'No transporter SLA data available': 'ટ્રાન્સપોર્ટરની સમયસર ડિલિવરીનો ડેટા નથી',
    'No transporter SLA data recorded': 'ટ્રાન્સપોર્ટરની સમયસર ડિલિવરીની નોંધ નથી',
    'No user distribution data available': 'યુઝર વહેંચણીનો ડેટા નથી',
    'On-Time Delivery (OTD %)': 'સમયસર ડિલિવરી (%)',
    'On-time Delivery %': 'સમયસર ડિલિવરી %',
    'On-time delivery performance': 'સમયસર ડિલિવરીની સ્થિતિ',
    'On-time delivery performance will appear here.': 'સમયસર ડિલિવરીની સ્થિતિ અહીં દેખાશે.',
    'On-time delivery: @value%': 'સમયસર ડિલિવરી: @value%',
    'Operating Branches': 'ચાલુ બ્રાન્ચ',
    'Overview KPIs & Metrics': 'બધા મુખ્ય આંકડા',
    'Parties with settlement delays beyond SLA terms': 'નક્કી સમય પછી પણ પેમેન્ટ ન કરનાર પાર્ટીઓ',
    'Payments & Receivables': 'પેમેન્ટ અને લેણું',
    'Payments Overdue': 'પેમેન્ટ બાકી',
    'Pending Dispatches': 'રવાના કરવાનું બાકી',
    'Percentage of contracted transport tonnage utilized':
        'નક્કી કરેલા ટ્રાન્સપોર્ટ ટનમાંથી કેટલું વપરાયું (%)',
    'Percentage of shipments delivered within scheduled SLA': 'નક્કી સમયમાં પહોંચેલો માલ (%)',
    'Platform brokerage revenue earned MTD': 'આ મહિને મળેલી બ્રોકરેજ',
    'Platform overview': 'કુલ માહિતી',
    'Procurement entities, distributors & FMCG buyers':
        'માલ ખરીદતી કંપનીઓ, ડિસ્ટ્રિબ્યુટર અને FMCG ખરીદનાર',
    'Real-time operational & business health metrics': 'કામકાજ અને વેપારના તાજા આંકડા',
    'Rec: ₹@receivedk  |  Out: ₹@outstandingk': 'મળ્યું: ₹@receivedk  |  બાકી: ₹@outstandingk',
    'Received and outstanding payments will appear here.': 'મળેલું અને બાકી પેમેન્ટ અહીં દેખાશે.',
    'Recent contracts': 'તાજેતરના કોન્ટ્રાક્ટ',
    'Registered users by role will appear here.': 'રોલ પ્રમાણે રજિસ્ટર્ડ યુઝર અહીં દેખાશે.',
    'SLA Target: 90%': 'લક્ષ્ય: ૯૦% સમયસર',
    'Search branch or admin': 'બ્રાન્ચ કે એડમિન શોધો',
    'Select Time Period': 'સમયગાળો પસંદ કરો',
    'Sellers @count': 'વેચનાર @count',
    'Shipments awaiting truck loading or delivery challan release':
        'ટ્રક લોડિંગ કે ડિલિવરી ચલણની રાહ જોતો માલ',
    'Sort': 'ક્રમ',
    'Sort branches': 'બ્રાન્ચનો ક્રમ',
    'Stakeholder Ecosystem': 'બધા જોડાયેલા લોકો',
    'Team members with operational role privileges': 'કામના અધિકારવાળા ટીમ મેમ્બર',
    'Top Buyers (GTV)': 'સૌથી મોટા ખરીદનાર (GTV)',
    'Top purchasing buyers will appear here once deals close.':
        'સોદા પાકા થયા પછી સૌથી મોટા ખરીદનાર અહીં દેખાશે.',
    'Total Pending / Aging': 'કુલ બાકી',
    'Total Settled / Received': 'કુલ મળ્યું',
    'Total deal value currently flag-marked for delayed payment':
        'મોડા પેમેન્ટવાળા સોદાની કુલ રકમ',
    'Total turnover across executed deals this month': 'આ મહિને પૂરા થયેલા સોદાનો કુલ વેપાર',
    'Transporter SLA': 'ટ્રાન્સપોર્ટરની સમયસર ડિલિવરી',
    'Updated @time': 'અપડેટ: @time',
    'User Distribution': 'યુઝર વહેંચણી',
    'User distribution by trading role': 'રોલ પ્રમાણે યુઝર',
    'Verified agro-processors, millers & stockists trading actively':
        'તપાસેલા મિલવાળા, પ્રોસેસર અને સ્ટોકિસ્ટ જે હાલ વેપાર કરે છે',
    'Vetted freight operators and logistics fleet partners':
        'તપાસેલા ટ્રાન્સપોર્ટ અને ગાડીવાળા પાર્ટનર',
    'Waiting for approval': 'મંજૂરીની રાહ',
    'Weighted commission yield per quintal traded': 'દરેક ક્વિન્ટલ પર સરેરાશ બ્રોકરેજ',
    '₹ at risk: ₹@valueL': 'અટકેલી રકમ: ₹@valueL',
    'Trading & Finance': 'વેપાર અને પૈસા',
    'Logistics': 'માલ પરિવહન',
    'Network': 'નેટવર્ક',
    'Contracts & Deals': 'કોન્ટ્રાક્ટ અને સોદા',
    'Logistics & Operations': 'માલ પરિવહન અને કામકાજ',
    'Network & Ecosystem': 'નેટવર્ક અને જોડાયેલા લોકો',

    // Task 5: KPI card actions
    'View Contracts': 'કોન્ટ્રાક્ટ જુઓ',
    'View Brokerage Bills': 'બ્રોકરેજ બિલ જુઓ',
    'View All Contracts': 'બધા કોન્ટ્રાક્ટ જુઓ',
    'View Delivery Challans': 'ડિલિવરી ચલણ જુઓ',
    'View Contract History': 'કોન્ટ્રાક્ટનો ઇતિહાસ જુઓ',
    'View Deals in Negotiation': 'ભાવતાલ ચાલુ સોદા જુઓ',
    'Branch Performance': 'બ્રાન્ચનું પ્રદર્શન',
  };
}
