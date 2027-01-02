/* =============================================================
   GRAY MATTER - GUIDED MENU FUNNEL CONFIGURATION
   =============================================================
   Single source of truth for the guided funnel:

     outcome  →  starting point  →  compatible options  →  plan

   Everything the funnel shows a customer is declared here - 
   labels, mappings, inclusions, displayed prices, displayed
   timelines, guidance labels, and checkout URLs. js/funnel.js
   renders it and owns no business copy of its own.

   -------------------------------------------------------------
   PRICING RULES (do not break these)
   -------------------------------------------------------------
   * A price or timeline may only appear here if it is already
     published and approved elsewhere on this site
     (pricing.html). Everything else uses status 'fit-check',
     which renders the approved fallback wording.
   * Never total add-ons into a single number. Add-on prices are
     shown per option, exactly as pricing.html states them.
   * No popularity, performance, or testimonial claims.

   -------------------------------------------------------------
   PAYMENT LINKS - READ BEFORE EDITING
   -------------------------------------------------------------
   CHECKOUT.links below is the ONLY place a real payment or
   deposit URL belongs. Every value ships empty on purpose. While
   a value is empty the plan's primary action stays "Send Your Plan"
   and submits through the existing inquiry form - no fake
   checkout is ever shown. Paste a real, verified URL (for
   example a Stripe Payment Link) to switch that one plan to a
   real payment handoff.
   ============================================================= */
(function (global) {
  'use strict';

  /* ---------------------------------------------------------------
     CHECKOUT CONFIGURATION
     ---------------------------------------------------------------
     links[planId] - a real external checkout / deposit URL, or ''.
       '' (the shipped default) => the plan's primary action is
       "Send Your Plan" and the configured plan is submitted through
       the last step of the funnel.
       A real https:// URL => the primary action becomes the plan's
       reserve label and opens that URL in a new tab.

     Only plans with checkoutMode 'deposit' may ever use a link.
     Plans with checkoutMode 'fit-check' need technical validation
     first, so they never take a payment - a link set on one of
     them is ignored by design (see resolveAction below).
  ---------------------------------------------------------------- */
  var CHECKOUT = {
    links: {
      'online-presence': '',
      'customer-actions': '',
      'opportunity-list': '',
      'workflow-time-saver': '',
      'ai-consulting': '',
      'custom-app': '',
      'process-system': '',
      'work-anywhere': '',
      'cost-cleanup': '',
      'security-setup': '',
      'backup-setup': '',
      'complete-protection': '',
      'pc-performance-protection': '',
      'business-checkup': '',
      'technology-partner': ''
    },
    /* Shown next to a real checkout button only. */
    depositNote: 'Secure checkout opens in a new tab. Your written scope and price are confirmed before any work begins.'
  };

  /* ---------------------------------------------------------------
     SHARED WORDING
  ---------------------------------------------------------------- */
  var COPY = {
    promise: 'Choose your goal. Build your plan. Approve before work starts.',
    headline: 'Describe what needs to change. Gray Matter Digital Technology Solutions identifies the right technology.',
    support: 'Grow. Save. Protect. Get it handled.',
    step1Heading: 'What Do You Want to Fix First?',
    step1Sub: 'Choose the result that would help your business most right now.',
    planTitle: 'Your Plan',
    planNote: 'Standard engagements are $500 or less for their agreed scope. Package credits cover included work. Additional choices are optional, separately scoped requests; no payment until scope approval.',
    confirmSub: 'Review your choices. Nothing starts until you approve the scope, price, and timeline.',
    reassuranceTitle: 'Nothing Starts Until You Approve',
    reassurance: [
      'You see exactly what is included.',
      'You know the full price.',
      'You approve the timeline.',
      'Then the work begins.'
    ],
    priceFallback: 'Written quote after scope review',
    timelineFallback: 'Schedule confirmed after scope review'
  };

  var FIT_PRICE = { display: COPY.priceFallback, status: 'fit-check' };
  var FIT_TIME = { display: COPY.timelineFallback, status: 'fit-check' };

  /* ---------------------------------------------------------------
     STEP 1 - OUTCOMES
  ---------------------------------------------------------------- */
  var outcomes = [
    {
      id: 'grow',
      legacyGoal: 'get-more-customers',
      title: 'Get More Customers',
      description: 'Make it easier for customers to find you, book and pay.',
      cta: 'Grow Your Business',
      icon: 'fa-arrow-trend-up',
      planTitle: 'Your Plan to Grow Your Business',
      shortGoal: 'Get more customers'
    },
    {
      id: 'operate',
      legacyGoal: 'save-time',
      title: 'Save Time and Money',
      description: 'Spend fewer hours on paperwork, follow-ups and repeated data entry.',
      cta: 'Save Time and Money',
      icon: 'fa-clock',
      planTitle: 'Your Plan to Save Time and Money',
      shortGoal: 'Save time and money'
    },
    {
      id: 'protect',
      legacyGoal: 'protect-my-business',
      title: 'Protect Your Business',
      description: 'Keep your accounts, devices, and important files safe.',
      cta: 'Protect What Matters',
      icon: 'fa-shield-halved',
      planTitle: 'Your Plan to Protect Your Business',
      shortGoal: 'Protect your business'
    },
    {
      id: 'support',
      legacyGoal: 'handle-it-for-me',
      title: 'Manage Business Technology',
      description: 'Get a clear plan or reliable ongoing help.',
      cta: 'Manage Technology',
      icon: 'fa-handshake-angle',
      planTitle: 'Your Technology Support Plan',
      shortGoal: 'Manage business technology'
    }
  ];

  /* ---------------------------------------------------------------
     OPTIONS
     ---------------------------------------------------------------
     Every option here adds separate scope, extra volume, ongoing
     labour, or another system. Nothing that a plan already
     includes is offered as an option.

     label - what the customer gains, in their words
     detail - one short sentence of explanation
     guide - restrained guidance label, or omitted
     priceNote - an add-on price already published on pricing.html
     upgrade - this option moves the build to a larger published
                package; rank picks the largest when several are on
  ---------------------------------------------------------------- */
  var options = {
    /* --- AI consulting options ---------------------------------- */
    'ai-forms': {
      label: 'Make Forms Work for AI Agents',
      detail: 'Quote, booking, and onboarding forms an AI assistant can finish for your customer.'
    },
    'ai-receptionist': {
      label: 'See If an AI Receptionist Fits',
      detail: 'The assessment reviews real calls before recommending a phone tool.',
      guide: 'Good if you miss calls while working'
    },
    'ai-command-center': {
      label: 'Bring AI Tools Into One Place',
      detail: 'The AI tools you already use, organized with a clear role for each.',
      guide: 'Good for AI-heavy teams'
    },

    /* --- custom app options ------------------------------------- */
    'app-booking': {
      label: 'Booking or Ordering',
      detail: 'Customers pick a time or build an order and confirm without a call.'
    },
    'app-portal': {
      label: 'A Portal or Internal Tool',
      detail: 'One small tool or prototype; production access systems are separately scoped.'
    },
    'app-payments': {
      label: 'Payments or Memberships',
      detail: 'One hosted payment link or a demo; custom billing is not included.'
    },
    'app-assistant': {
      label: 'An Assistant That Knows the Business',
      detail: 'Fit-tested local demo using approved non-sensitive sample records on compatible existing hardware.'
    },

    /* --- website options ---------------------------------------- */
    'web-booking': {
      label: 'Let Customers Book Online',
      detail: 'Customers pick a time themselves instead of calling or messaging you.',
      guide: 'Recommended for appointment businesses',
      upgrade: {
        rank: 2,
        price: { display: '$349 fixed scope', status: 'approved' },
        timeline: { display: 'Target 3–5 business days', status: 'approved' },
        includes: ['Up to 3 pages', 'One hosted booking or quote-request flow', 'Basic SEO and analytics, one revision'],
        why: 'One hosted booking or quote-request flow fits the $349 Business Site.'
      }
    },
    'web-payments': {
      label: 'Take Payments Online',
      detail: 'Customers pay you from the website instead of chasing an invoice.',
      upgrade: {
        rank: 3,
        price: { display: '$499 fixed scope', status: 'approved' },
        timeline: { display: 'Target 5–7 business days', status: 'approved' },
        includes: ['Up to 4 pages', 'One hosted booking or order flow', 'One hosted payment link, basic confirmation and analytics'],
        why: 'One hosted payment link fits the $499 Book & Get Paid package.'
      }
    },
    'web-store': {
      label: 'Sell Products Online',
      detail: 'One hosted checkout for a single product; custom stores are not included.',
      upgrade: {
        rank: 3,
        price: { display: '$499 fixed scope', status: 'approved' },
        timeline: { display: 'Target 5–7 business days', status: 'approved' },
        includes: ['Up to 4 pages', 'One hosted order flow or single-product checkout', 'One hosted payment link, basic confirmation and analytics'],
        why: 'A single-product hosted checkout fits the $499 Book & Get Paid package; a full custom store is not included.'
      }
    },
    'web-copy': {
      label: 'Website Copywriting',
      detail: 'One page of customer-focused copy using your business facts.',
      priceNote: 'Separate optional service: $99 for one page of copy'
    },
    'web-google': {
      label: 'Improve Google Visibility',
      detail: 'One small site: titles, descriptions, sitemap and Search Console setup.',
      priceNote: 'Separate optional service: $149 for focused SEO'
    },
    'web-email-marketing': {
      label: 'Stay in Touch by Email',
      detail: 'One welcome email and opt-in form using your existing platform.',
      priceNote: 'Separate optional service: $149 for one opt-in and welcome email'
    },
    'web-care': {
      label: 'Keep It Updated Every Month',
      detail: 'One site: basic uptime check and up to 30 minutes of minor edits per month.',
      guide: 'Optional ongoing protection',
      priceNote: 'Optional ongoing care: $49/month, up to 30 minutes of edits'
    },

    /* --- opportunity finder -------------------------------------- */
    'opp-wider-area': {
      label: 'Search a Wider Area',
      detail: 'Look beyond your local area for businesses worth contacting.'
    },
    'opp-contracts': {
      label: 'Include Contract Opportunities',
      detail: 'Add government, corporate, and subcontracting opportunities to the search.'
    },
    'opp-recurring': {
      label: 'Monthly Prospect List',
      detail: 'Recurring research so the list does not go stale.',
      guide: 'Optional ongoing protection'
    },

    /* --- workflow automation ------------------------------------- */
    'flow-social-orders': {
      label: 'Turn Facebook & Instagram Messages Into Tracked Orders',
      detail: 'Customers and orders from your social inbox get captured, tracked, and followed up on. You keep talking to customers yourself.',
      guide: 'Good for social-first businesses'
    },
    'flow-confirmations': {
      label: 'Automate Confirmations',
      detail: 'Appointment confirmations and reminders go out without you touching them.'
    },
    'flow-followups': {
      label: 'Automate Follow-Ups',
      detail: 'Quote and lead follow-ups send on time, every time.'
    },
    'flow-reviews': {
      label: 'Ask for Reviews After the Job',
      detail: 'A review request goes out once the work is finished.'
    },
    'flow-records': {
      label: 'Stop Double-Entering Customer Details',
      detail: 'Customer information moves between your tools by itself.'
    },
    'flow-invoices': {
      label: 'Automate Invoices',
      detail: 'Invoicing and scheduling steps run on their own schedule.'
    },
    'flow-ai-command-center': {
      label: 'Bring AI Tools Into One Place',
      detail: 'ChatGPT, Claude, Gemini, and the other AI tools you use get organized into one simple system with a clear role for each.',
      guide: 'Good for AI-heavy teams'
    },

    /* --- process & documentation --------------------------------- */
    'doc-checklists': {
      label: 'Add Job Checklists',
      detail: 'Short checklists your team can follow on an actual job.',
      guide: 'Good for teams'
    },
    'doc-runbooks': {
      label: 'Add Runbooks for What Goes Wrong',
      detail: 'Written steps for the problems that keep interrupting you.'
    },
    'doc-training': {
      label: 'Train the Team on the New System',
      detail: 'A working session so staff can use the documented process.',
      guide: 'Good for teams'
    },
    'doc-upkeep': {
      label: 'Keep Documentation Current',
      detail: 'Scheduled reviews so the procedures do not go out of date.',
      guide: 'Optional ongoing protection'
    },

    /* --- work from anywhere -------------------------------------- */
    'remote-devices': {
      label: 'Set Up More Devices',
      detail: 'Additional laptops, phones, or tablets beyond the first one.'
    },
    'remote-team': {
      label: 'Give Staff Their Own Access',
      detail: 'Each person gets what they need, and only what they need.',
      guide: 'Good for teams'
    },
    'remote-backup': {
      label: 'Keep Files Safely Backed Up',
      detail: 'Add a protected copy of the files you would hate to lose.',
      guide: 'Best for important files'
    },

    /* --- technology cost cleanup --------------------------------- */
    'cost-cancel': {
      label: 'Cancel and Consolidate',
      detail: 'The service includes handling approved cancellations and downgrades.'
    },
    'cost-recheck': {
      label: 'Review Costs Each Quarter',
      detail: 'A repeat review so the waste does not creep back.',
      guide: 'Optional ongoing protection'
    },

    /* --- protection ---------------------------------------------- */
    'prot-accounts': {
      label: 'Secure Business Accounts',
      detail: 'Lock down business email and logins, and remove access people no longer need.',
      guide: 'Recommended for your plan'
    },
    'prot-devices': {
      label: 'Protect More Devices',
      detail: 'Cover the extra laptops, phones, and tablets your business runs on.'
    },
    'prot-backup': {
      label: 'Keep Files Safely Backed Up',
      detail: 'Automatic backup of the records, photos, and documents you cannot replace.',
      guide: 'Best for important files'
    },
    'prot-restore-test': {
      label: 'Make Sure Recovery Works',
      detail: 'Test your backup so you know your files can actually be restored.',
      guide: 'Recommended for your plan'
    },
    'prot-training': {
      label: 'Train Staff on Security',
      detail: 'A short session on the scams and mistakes that cause most incidents.',
      guide: 'Good for teams'
    },
    'prot-monitoring': {
      label: 'Watch for Problems Each Month',
      detail: 'A monthly check that backups ran and nothing has quietly broken.',
      guide: 'Optional ongoing protection'
    },

    /* --- ongoing support ----------------------------------------- */
    'partner-people': {
      label: 'Cover More People and Devices',
      detail: 'Support for a bigger team than a single owner-operator.'
    },
    'partner-website': {
      label: 'Include Website Updates',
      detail: 'Content and page changes handled as part of the same arrangement.'
    },
    'partner-backups': {
      label: 'Monitor Backups Too',
      detail: 'Backups get checked on a schedule instead of when someone remembers.',
      guide: 'Best for important files'
    }
  };

  /* ---------------------------------------------------------------
     STEP 2 - STARTING POINTS
     ---------------------------------------------------------------
     checkoutMode:
       'deposit' - a defined, published package. May use a real
                     checkout link when one is configured.
       'fit-check' - needs technical validation before any money
                     changes hands. Never takes a payment.
  ---------------------------------------------------------------- */
  var plans = [
    /* ---------------- GET MORE CUSTOMERS ----------------------- */
    {
      id: 'online-presence',
      goal: 'grow',
      name: 'Professional Online Presence',
      result: 'Give customers one professional place to find you, trust you, and contact you.',
      icon: 'fa-desktop',
      service: 'business-websites',
      serviceName: 'Website Solutions',
      detailUrl: 'services/business-websites',
      price: { display: '$199 fixed scope', status: 'approved' },
      timeline: { display: 'Target 2–3 business days', status: 'approved' },
      includes: ['One mobile-friendly page', 'Contact form and basic SEO', 'One revision and handoff'],
      excludes: 'Booking and payment collection are standard when relevant; custom stores are separate.',
      options: ['web-booking', 'web-copy', 'web-google', 'web-care'],
      checkoutMode: 'fit-check',
      reserveLabel: 'Request Your Project',
      rank: 1
    },
    {
      id: 'customer-actions',
      goal: 'grow',
      name: 'Customer Action System',
      result: 'Let customers book, request a quote, register, or pay online.',
      icon: 'fa-calendar-check',
      service: 'business-websites',
      serviceName: 'Website Solutions',
      detailUrl: 'services/business-websites',
      price: { display: '$349 fixed scope', status: 'approved' },
      timeline: { display: 'Target 3–5 business days', status: 'approved' },
      includes: ['Up to 3 pages', 'One hosted booking or quote-request flow', 'Basic SEO and analytics, one revision'],
      excludes: 'Booking and payment collection are standard where relevant; custom stores are excluded.',
      options: ['web-payments', 'web-store', 'web-email-marketing', 'web-copy', 'web-google', 'web-care'],
      checkoutMode: 'fit-check',
      reserveLabel: 'Request Your Project',
      rank: 2
    },
    {
      id: 'opportunity-list',
      goal: 'grow',
      name: 'Opportunity Finder',
      result: 'Receive a focused list of customers, contracts, or opportunities worth pursuing.',
      icon: 'fa-bullseye',
      service: 'business-opportunity-finder',
      serviceName: 'Business Opportunity Finder',
      detailUrl: 'services/business-opportunity-finder',
      price: { display: '$149 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One local target market', 'Up to 15 qualified public leads', 'Contact details where available; no outreach'],
      excludes: 'One defined starter engagement. Additional requested work is only considered as a separately approved phase; fees for external tools and hardware are separate.',
      options: ['opp-wider-area', 'opp-contracts', 'opp-recurring'],
      checkoutMode: 'fit-check'
    },

    /* ---------------- SAVE TIME AND MONEY ---------------------- */
    {
      id: 'workflow-time-saver',
      goal: 'operate',
      name: 'Workflow Time-Saver',
      result: 'Automate follow-up, scheduling, order tracking, and customer updates.',
      icon: 'fa-diagram-project',
      service: 'workflow-automation',
      serviceName: 'Workflow Automation',
      detailUrl: 'services/workflow-automation',
      price: { display: '$249 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One repeatable task', 'Up to two compatible existing tools', 'Test and handoff'],
      excludes: 'One defined starter engagement; other requests and software costs are separate.',
      options: ['flow-social-orders', 'flow-ai-command-center', 'flow-confirmations', 'flow-followups', 'flow-reviews', 'flow-records', 'flow-invoices'],
      checkoutMode: 'fit-check'
    },
    {
      id: 'ai-consulting',
      goal: 'operate',
      name: 'AI Consulting',
      result: 'Find the right task for AI, set up the tool, and train your team to use it.',
      icon: 'fa-robot',
      service: 'ai-consulting',
      serviceName: 'AI Consulting',
      detailUrl: 'services/ai-consulting',
      price: { display: '$149 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One AI tool', 'One repeatable use case', 'Written instructions and walkthrough'],
      excludes: 'One defined starter engagement. Additional requested work is only considered as a separately approved phase; fees for external tools and hardware are separate.',
      options: ['ai-forms', 'ai-receptionist', 'ai-command-center'],
      checkoutMode: 'fit-check'
    },
    {
      id: 'custom-app',
      goal: 'operate',
      name: 'Custom App or AI Tool',
      result: 'Get a booking app, payment system, client portal or private AI tool scoped to your business.',
      icon: 'fa-code',
      service: 'custom-apps-ai',
      serviceName: 'Custom Apps & AI',
      detailUrl: 'services/apps-and-ai',
      price: { display: '$499 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One small single-purpose calculator, form or prototype', 'Or local AI starter on compatible existing hardware with approved non-sensitive samples', 'Fit check and handoff; no custom production backend or sensitive records'],
      excludes: 'One defined starter engagement; other requests and software costs are separate.',
      options: ['app-booking', 'app-portal', 'app-payments', 'app-assistant'],
      checkoutMode: 'fit-check'
    },
    {
      id: 'process-system',
      goal: 'operate',
      name: 'Business Process System',
      result: 'Organize documents, forms, procedures and approvals so staff can find and use them.',
      icon: 'fa-folder-tree',
      service: 'process-documentation',
      serviceName: 'Process & Documentation Systems',
      detailUrl: 'services/process-documentation',
      price: { display: '$199 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One workflow', 'Up to three short procedures', 'Use existing tools'],
      excludes: 'One defined starter engagement; other requests and software costs are separate.',
      options: ['doc-checklists', 'doc-runbooks', 'doc-training', 'doc-upkeep'],
      checkoutMode: 'fit-check'
    },
    {
      id: 'work-anywhere',
      goal: 'operate',
      name: 'Work From Anywhere Setup',
      result: 'Securely reach business tools and files from wherever work happens.',
      icon: 'fa-location-dot',
      service: 'work-from-anywhere',
      serviceName: 'Work From Anywhere',
      detailUrl: 'services/work-from-anywhere',
      price: { display: '$149 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One user', 'One device', 'One existing account or shared folder'],
      excludes: 'One defined starter engagement; other requests and software costs are separate.',
      options: ['remote-devices', 'remote-team', 'remote-backup'],
      checkoutMode: 'fit-check'
    },
    {
      id: 'cost-cleanup',
      goal: 'operate',
      name: 'Technology Cost Cleanup',
      result: 'Find unused, duplicated, or unnecessarily expensive technology.',
      icon: 'fa-receipt',
      service: 'technology-cost-cleanup',
      serviceName: 'Technology Cost Cleanup',
      detailUrl: 'services/technology-cost-cleanup',
      price: { display: '$99 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['Review up to 10 subscriptions', 'Flag duplication and unused accounts', 'Savings estimate, cancel only with approval'],
      excludes: 'One defined starter engagement; other requests and software costs are separate.',
      options: ['cost-cancel', 'cost-recheck'],
      checkoutMode: 'fit-check'
    },

    /* ---------------- PROTECT MY BUSINESS ---------------------- */
    {
      id: 'security-setup',
      goal: 'protect',
      name: 'Business Security Setup',
      result: 'Strengthen accounts, devices, access, and everyday security practices.',
      icon: 'fa-lock',
      service: 'business-security',
      serviceName: 'Business Security',
      detailUrl: 'services/business-security',
      price: { display: '$199 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One user, up to three accounts', 'MFA and access review', 'Owner-approved changes'],
      excludes: 'One defined starter engagement; other requests and software costs are separate.',
      options: ['prot-devices', 'prot-training', 'prot-backup', 'prot-monitoring'],
      checkoutMode: 'fit-check'
    },
    {
      id: 'backup-setup',
      goal: 'protect',
      name: 'Backup & Recovery Setup',
      result: 'Protect essential files and establish a tested recovery process.',
      icon: 'fa-hard-drive',
      service: 'backup-recovery',
      serviceName: 'Backup & Recovery',
      detailUrl: 'services/backup-recovery',
      price: { display: '$199 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One computer and one backup destination', 'Test restore', 'Handoff instructions'],
      excludes: 'One defined starter engagement; other requests and software costs are separate.',
      options: ['prot-restore-test', 'prot-devices', 'prot-accounts', 'prot-monitoring'],
      checkoutMode: 'fit-check'
    },
    {
      id: 'complete-protection',
      goal: 'protect',
      name: 'Complete Protection Package',
      badge: 'Most Complete',
      result: 'Security and backup combined into one coordinated setup.',
      icon: 'fa-shield-halved',
      service: 'business-security',
      serviceName: 'Business Security + Backup & Recovery',
      detailUrl: 'services/business-security',
      alsoUrl: 'services/backup-recovery',
      alsoName: 'Backup & Recovery',
      price: { display: '$349 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One user and one computer', 'Account protection and backup setup', 'One verified restore'],
      excludes: 'One defined starter engagement; other requests and software costs are separate.',
      options: ['prot-devices', 'prot-backup', 'prot-restore-test', 'prot-training', 'prot-monitoring', 'prot-accounts'],
      checkoutMode: 'fit-check'
    },

    /* ---------------- HANDLE MY TECHNOLOGY --------------------- */
    {
      id: 'pc-performance-protection',
      goal: 'support',
      name: 'PC Performance Protection',
      result: 'Keep your most important Windows apps responsive with a tailored background performance setup.',
      icon: 'fa-gauge-high',
      service: 'pc-performance-protection',
      serviceName: 'PC Performance Protection',
      detailUrl: 'services/pc-performance-protection',
      price: { display: '$79 scoped starter', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One Windows computer', 'Review up to six priority apps', 'Test and explain how to undo changes'],
      excludes: 'Not a guarantee against freezes or a replacement for hardware repairs.',
      options: [],
      checkoutMode: 'fit-check'
    },
    {
      id: 'business-checkup',
      goal: 'support',
      name: 'Business Technology Checkup',
      badge: 'One-Time',
      result: 'The checkup reviews your primary systems and provides a one-page action plan.',
      icon: 'fa-clipboard-check',
      service: 'business-technology-checkup',
      serviceName: 'Business Technology Checkup',
      detailUrl: 'services/business-technology-checkup',
      price: { display: '$99 flat', status: 'approved' },
      timeline: { display: 'One 45-minute remote session plus a one-page plan', status: 'approved' },
      includes: ['Review of your primary device, website, accounts and software', 'Security, backup, and cost gaps identified', 'A prioritized plan you are free to act on yourself', 'The $99 is credited toward a project booked within 30 days'],
      excludes: 'This is the review and the plan. There is no obligation to purchase implementation afterwards.',
      options: [],
      checkoutMode: 'fit-check'
    },
    {
      id: 'technology-partner',
      goal: 'support',
      name: 'Technology Partner',
      badge: 'Ongoing',
      result: 'Ongoing guidance, maintenance, coordination, and support without hiring full-time technology staff.',
      icon: 'fa-headset',
      service: 'technology-partner',
      serviceName: 'Technology Partner',
      detailUrl: 'services/technology-partner',
      price: { display: '$99/month', status: 'fit-check' },
      timeline: FIT_TIME,
      includes: ['One remote support hour per month', 'One check-in', 'More work separately agreed; no 24/7 support'],
      excludes: 'One defined starter engagement. Additional requested work is only considered as a separately approved phase; fees for external tools and hardware are separate.',
      options: ['partner-people', 'partner-website', 'partner-backups'],
      checkoutMode: 'fit-check'
    }
  ];


  /* Approved audience packages and common Agile work credits. */
  var corePricing = {
  "audiences": [
    {
      "id": "solo",
      "label": "Individuals & Solo Entrepreneurs",
      "short": "Individuals & Solo",
      "plans": [
        "solo-starter",
        "solo-standard",
        "solo-complete"
      ],
      "membership": "technology-partner"
    },
    {
      "id": "business",
      "label": "Businesses",
      "short": "Businesses",
      "plans": [
        "online-presence",
        "customer-actions",
        "business-complete"
      ],
      "membership": "partner-business"
    },
    {
      "id": "organization",
      "label": "Organizations",
      "short": "Organizations",
      "plans": [
        "organization-starter",
        "organization-standard",
        "organization-complete"
      ],
      "membership": "partner-organization"
    }
  ],
  "packages": [
    [
      "solo-starter",
      "grow",
      "Individual Starter",
      "Get set up",
      99,
      4,
      "Connect booking and payments or fix a specific problem.",
      [
        "Existing-site booking + payments",
        "Or a scoped technology improvement",
        "Guides, templates and handoff"
      ],
      "One chosen supported setup or scope; no new website in this package."
    ],
    [
      "solo-standard",
      "grow",
      "Individual Standard",
      "Get online",
      199,
      5,
      "Launch a commercial website for your passion or business.",
      [
        "One-page commercial website",
        "Booking, payments and intake included",
        "Basic SEO and walkthrough"
      ],
      "One compatible hosted booking flow and one hosted payment/deposit link when relevant; provider fees separate."
    ],
    [
      "solo-complete",
      "grow",
      "Individual Complete",
      "Grow your business",
      299,
      6,
      "Build a more complete online presence.",
      [
        "Up to two standard pages",
        "Booking and payment collection",
        "One supported small workflow"
      ],
      "One compatible hosted booking and payment flow; one bounded workflow subject to fit."
    ],
    [
      "online-presence",
      "grow",
      "Business Starter",
      "Business essentials",
      199,
      5,
      "Make it easy for customers to find, book and pay you.",
      [
        "One-page commercial website",
        "Booking, payments and intake included",
        "Basic SEO and walkthrough"
      ],
      "One compatible hosted booking and payment flow; provider fees separate."
    ],
    [
      "customer-actions",
      "grow",
      "Business Standard",
      "Streamline operations",
      349,
      7,
      "Give customers a smoother experience.",
      [
        "Up to three standard pages",
        "Booking and payment collection",
        "One scoped customer workflow"
      ],
      "One compatible hosted booking and payment flow; one scoped customer workflow."
    ],
    [
      "business-complete",
      "grow",
      "Business Complete",
      "Complete business setup",
      499,
      10,
      "Connect the everyday steps that bring you customers.",
      [
        "Up to four standard pages",
        "Booking and payment collection",
        "One automated follow-up or intake flow"
      ],
      "One compatible hosted booking and payment flow; no custom store backend."
    ],
    [
      "organization-starter",
      "support",
      "Organization Starter",
      "Organize intake",
      299,
      6,
      "Bring member or team requests into one place.",
      [
        "One member or team intake system",
        "Existing supported tool",
        "Training and handoff"
      ],
      "One compatible existing tool and one bounded intake process; no production regulated data."
    ],
    [
      "organization-standard",
      "support",
      "Organization Standard",
      "Simplify paperwork",
      399,
      8,
      "Reduce manual document and approval steps.",
      [
        "One shared document/approval workflow",
        "Agreed roles and permissions",
        "Test and walkthrough"
      ],
      "One bounded existing-tool workflow; scope and permissions confirmed before work."
    ],
    [
      "organization-complete",
      "support",
      "Organization Complete",
      "Improve operations",
      499,
      10,
      "Develop a focused solution for a specific bottleneck.",
      [
        "Bounded internal tool prototype or",
        "Non-sensitive private AI pilot",
        "Handoff and defined acceptance"
      ],
      "Compatible customer hardware and approved non-sensitive sample records only; no production regulated-data deployment."
    ]
  ],
  "memberships": [
    [
      "technology-partner",
      "Individual / Solo Membership",
      99,
      2
    ],
    [
      "partner-business",
      "Business Membership",
      229,
      5
    ],
    [
      "partner-organization",
      "Organization Membership",
      449,
      10
    ]
  ],
  "workTypes": [
    [
      "work-ticket",
      "Ticket",
      50,
      1,
      "One small change or fix to an existing system.",
      "Fix a broken contact link."
    ],
    [
      "work-spike",
      "Spike",
      100,
      2,
      "A time-boxed investigation with findings and a recommendation.",
      "Find why a form stops sending emails."
    ],
    [
      "work-story",
      "Story",
      100,
      2,
      "One defined capability that the customer can use and test.",
      "Send an appointment confirmation."
    ],
    [
      "work-feature",
      "Feature",
      200,
      4,
      "One complete function made up of one or more steps.",
      "Build a simple quote calculator."
    ],
    [
      "work-epic",
      "Epic",
      350,
      7,
      "A group of related capabilities that solves one larger business need.",
      "Intake, confirmations and follow-ups."
    ],
    [
      "work-project",
      "Project",
      500,
      10,
      "A small complete solution with agreed deliverables, testing and handoff.",
      "A scoped commercial website and customer workflow."
    ]
  ]
};
  var scopedWork = {
  "opportunity-list": [
    100,
    2,
    "Story",
    [
      "One local target market",
      "Up to 10 qualified public leads",
      "Contact details where available; no outreach"
    ]
  ],
  "workflow-time-saver": [
    200,
    4,
    "Feature",
    [
      "One scoped supported workflow",
      "Use compatible existing tools",
      "Test and handoff"
    ]
  ],
  "ai-consulting": [
    100,
    2,
    "Story",
    [
      "One AI tool",
      "One repeatable use case",
      "Written instructions and walkthrough"
    ]
  ],
  "custom-app": [
    500,
    10,
    "Project",
    [
      "One bounded tool or prototype",
      "Or local AI pilot on compatible existing hardware using approved non-sensitive samples",
      "Fit check and handoff; no complex backend or sensitive records"
    ]
  ],
  "process-system": [
    200,
    4,
    "Feature",
    [
      "One scoped workflow",
      "Up to three short procedures",
      "Use existing tools"
    ]
  ],
  "work-anywhere": [
    100,
    2,
    "Story",
    [
      "One user",
      "One device",
      "One existing account or shared folder"
    ]
  ],
  "cost-cleanup": [
    100,
    2,
    "Spike",
    [
      "Review up to five subscriptions",
      "Flag duplication and unused accounts",
      "Savings estimate; cancel only with approval"
    ]
  ],
  "security-setup": [
    200,
    4,
    "Feature",
    [
      "One user, up to three accounts",
      "MFA and access review",
      "Owner-approved changes"
    ]
  ],
  "backup-setup": [
    200,
    4,
    "Feature",
    [
      "One computer and one backup destination",
      "Test restore",
      "Handoff instructions"
    ]
  ],
  "complete-protection": [
    350,
    7,
    "Epic",
    [
      "One user and one computer",
      "Account protection and backup setup",
      "One verified restore"
    ]
  ],
  "pc-performance-protection": [
    100,
    2,
    "Story",
    [
      "One eligible Windows computer",
      "Review up to six priority apps",
      "Test and explain undo"
    ]
  ]
};

  function installPlan(obj) {
    var existing = plans.find(function (p) { return p.id === obj.id; });
    if (existing) Object.assign(existing, obj);
    else plans.push(obj);
  }
  var baseNote = 'Written scope, price and timeline before work starts. Hardware and third-party fees disclosed separately. Package credits cover the agreed work, not an extra balance.';
  corePricing.packages.forEach(function (p) {
    var web = p[1] === 'grow';
    installPlan({ id:p[0], goal:p[1], name:p[2], displayName:p[3], result:p[6],
      icon:web?'fa-desktop':'fa-folder-tree', service:web?'business-websites':'process-documentation',
      serviceName:web?'Website Solutions':'Organization solutions',
      detailUrl:web?'services/business-websites':'services/process-documentation',
      price:{display:'$'+p[4]+' · '+p[5]+' work credits',status:'approved'}, credits:p[5], amount:p[4],
      timeline:FIT_TIME, includes:p[7], excludes:p[8]+' '+baseNote,
      options:[], checkoutMode:'fit-check', directOnly:!['online-presence','customer-actions','business-complete'].includes(p[0]) });
  });
  corePricing.memberships.forEach(function(p) {
    installPlan({id:p[0],goal:'support',name:p[1],result:'Optional ongoing work-credit capacity for approved tasks.',
      icon:'fa-headset',service:'technology-partner',serviceName:'Technology Partner',detailUrl:'services/technology-partner',
      price:{display:'$'+p[2]+'/month · '+p[3]+' work credits',status:'approved'},credits:p[3],amount:p[2],timeline:FIT_TIME,
      includes:[p[3]+' work credits per month','Apply to scoped, approved work','No unlimited support or automatic overage'],
      excludes:'Membership request only; billing and work reservation rules confirmed in writing before activation.',options:[],checkoutMode:'fit-check',directOnly:p[0]!=='technology-partner'});
  });
  corePricing.workTypes.forEach(function(p){
    installPlan({id:p[0],goal:'support',name:p[1]+' — pay as you go',result:p[4],icon:'fa-ticket',
      service:'business-technology-checkup',serviceName:'Agile work menu',detailUrl:'pricing#custom-work',
      price:{display:'$'+p[2]+' · '+p[3]+' work credit'+(p[3]===1?'':'s'),status:'approved'},credits:p[3],amount:p[2],timeline:FIT_TIME,
      includes:[p[4],'Example: '+p[5],'Agreed scope and completion check'],excludes:baseNote,options:[],checkoutMode:'fit-check',directOnly:true});
  });
  Object.keys(scopedWork).forEach(function(id){
    var p=plans.find(function(p){return p.id===id;});var s=scopedWork[id];
    if(!p)return;
    p.price={display:'$'+s[0]+' · '+s[1]+' work credits ('+s[2]+')',status:'fit-check'};
    p.credits=s[1];p.amount=s[0];p.includes=s[3];
  });
  installPlan({id:'simple-feature',goal:'grow',name:'Quote calculator feature',result:'Build one simple quote calculator with agreed inputs and output.',icon:'fa-calculator',service:'custom-apps-ai',serviceName:'Custom Apps & AI',detailUrl:'services/apps-and-ai',price:{display:'$200 · 4 work credits',status:'fit-check'},amount:200,credits:4,timeline:FIT_TIME,includes:['One scoped quote calculator','Agreed inputs and pricing rules','Test and handoff'],excludes:baseNote,options:[],checkoutMode:'fit-check',directOnly:true});
  installPlan({id:'pc-quick-fix',goal:'protect',name:'PC optimization ticket',result:'One small supported optimization to an existing Windows computer.',icon:'fa-gauge-high',service:'pc-performance-protection',serviceName:'PC Performance Protection',detailUrl:'services/pc-performance-protection',price:{display:'$50 · 1 work credit',status:'fit-check'},amount:50,credits:1,timeline:FIT_TIME,includes:['One small supported change','Test and explain how to undo it'],excludes:baseNote,options:[],checkoutMode:'fit-check',directOnly:true});
  options['web-booking']={label:'Booking included',detail:'One compatible hosted booking flow included when relevant.'};
  options['web-payments']={label:'Payment collection included',detail:'One compatible hosted payment/deposit link included when relevant.'};
  options['web-store']={label:'Discuss a custom store',detail:'Complex stores are scoped separately.'};
  options['web-copy'].priceNote='Separate optional Story: $100 / 2 work credits';
  options['web-google'].priceNote='Separate optional Feature: $200 / 4 work credits';
  options['web-email-marketing'].priceNote='Separate optional Story: $100 / 2 work credits';
  options['web-care'].priceNote='Optional work-credit membership from $99/month';
  ['online-presence','customer-actions','business-complete','solo-standard','solo-complete'].forEach(function(id){
    var plan=plans.find(function(p){return p.id===id;});
    plan.options=['web-copy','web-google','web-email-marketing','web-care'];
  });

  // The four core service families are the same throughout the site.
  outcomes[0].title='Websites';outcomes[1].title='Operations';outcomes[2].title='Security';
  outcomes[3]={id:'ai',legacyGoal:'save-time',title:'AI',description:'Put AI to work in your day-to-day operations.',cta:'Explore AI',icon:'fa-brain',planTitle:'Your AI Plan',shortGoal:'Use AI'};
  plans.forEach(function(p){if(p.goal==='support')p.goal='operate';if(['ai-consulting','custom-app','simple-feature'].includes(p.id))p.goal='ai';if(p.id==='pc-performance-protection')p.goal='protect';if(p.id==='opportunity-list')p.goal='operate';});
  /* ---------------------------------------------------------------
     GUIDED RECOMMENDATION - three questions, one answer
  ---------------------------------------------------------------- */
  var questions = [
    {
      id: 'result',
      label: 'What result would help most right now?',
      options: [
        { id: 'grow', label: 'Get more customers' },
        { id: 'operate', label: 'Save time and money' },
        { id: 'protect', label: 'Protect your business' },
        { id: 'ai', label: 'Use AI in my business' }
      ]
    },
    {
      id: 'frustration',
      label: 'What is causing the most frustration?',
      options: [
        { id: 'find-me', label: 'People can’t find me or book me' },
        { id: 'who-to-call', label: 'I don’t know who to call next' },
        { id: 'ai-start', label: 'I want to use AI but don’t know where to start' },
        { id: 'busywork', label: 'The same work eats my week' },
        { id: 'nothing-written', label: 'Nothing is written down' },
        { id: 'costs', label: 'I’m paying for things nobody uses' },
        { id: 'risk', label: 'I could lose files or get hacked' },
        { id: 'lands-on-me', label: 'Technology keeps landing on me' }
      ]
    },
    {
      id: 'mode',
      label: 'Do you want a one-time solution or ongoing help?',
      options: [
        { id: 'once', label: 'One time: fix it and hand it over' },
        { id: 'ongoing', label: 'Ongoing: keep it working for me' },
        { id: 'unsure', label: 'Not sure yet' }
      ]
    }
  ];

  /* First matching rule wins, so the specific ones come first.
     `why` is one plain sentence built from what the customer said. */
  var rules = [
    { when: { result: 'ai' }, plan: 'ai-consulting', why: 'start by choosing one useful task and learning how to use AI for it.' },

    { when: { frustration: 'ai-start' }, plan: 'ai-consulting',
      why: 'you want to use AI, and picking one task worth doing comes before picking a tool.' },
    { when: { result: 'support', mode: 'ongoing' }, plan: 'technology-partner',
      why: 'you want technology handled for you on an ongoing basis, not one job at a time.' },
    { when: { result: 'support' }, plan: 'business-checkup',
      why: 'you want technology handled, and the cheapest way to hand it over is to find out what you actually have first.' },
    { when: { frustration: 'lands-on-me', mode: 'ongoing' }, plan: 'technology-partner',
      why: 'technology keeps landing on you, and you want someone to keep it working instead of a one-time fix.' },

    { when: { result: 'protect', frustration: 'risk' }, plan: 'complete-protection',
      why: 'losing files and getting hacked are two halves of the same problem, so they are worth solving together.' },
    { when: { result: 'protect', mode: 'ongoing' }, plan: 'complete-protection',
      why: 'you want protection that keeps working, and security and backup are easiest to keep working as one plan.' },
    { when: { result: 'protect' }, plan: 'security-setup',
      why: 'most small-business incidents start with account access someone forgot to remove.' },
    { when: { frustration: 'risk' }, plan: 'complete-protection',
      why: 'you named losing files or getting hacked as the worry, and those two are worth solving together.' },

    { when: { result: 'grow', frustration: 'who-to-call' }, plan: 'opportunity-list',
      why: 'you want more customers but not knowing who to contact is the thing stopping you.' },
    { when: { result: 'grow', frustration: 'find-me' }, plan: 'customer-actions',
      why: 'people cannot find you or book you, so the fastest change is one place that answers their questions and takes the booking.' },
    { when: { result: 'grow', mode: 'ongoing' }, plan: 'customer-actions',
      why: 'you want more customers arriving without you chasing them, which is what letting people book themselves does.' },
    { when: { result: 'grow' }, plan: 'online-presence',
      why: 'one professional place people can find and trust is the shortest path to more customers.' },
    { when: { frustration: 'find-me' }, plan: 'online-presence',
      why: 'people cannot find you, so being findable comes before anything else.' },
    { when: { frustration: 'who-to-call' }, plan: 'opportunity-list',
      why: 'not knowing who to contact is the thing slowing you down.' },

    { when: { result: 'operate', frustration: 'nothing-written' }, plan: 'process-system',
      why: 'automating something that only exists in your head just makes the mess run faster, so it gets written down first.' },
    { when: { result: 'operate', frustration: 'costs' }, plan: 'cost-cleanup',
      why: 'you suspect you are paying for things nobody uses, and you cannot cut what you cannot see.' },
    { when: { result: 'operate' }, plan: 'workflow-time-saver',
      why: 'the repetitive parts of your week are the easiest thing to hand to a system.' },
    { when: { frustration: 'nothing-written' }, plan: 'process-system',
      why: 'nothing being written down sits underneath most of the other problems.' },
    { when: { frustration: 'costs' }, plan: 'cost-cleanup',
      why: 'you are paying for things nobody uses, and that is money you can stop spending this month.' },
    { when: { frustration: 'busywork' }, plan: 'workflow-time-saver',
      why: 'the same work eating your week is the easiest thing to measurably reduce.' },
    { when: { frustration: 'lands-on-me' }, plan: 'business-checkup',
      why: 'technology keeps landing on you, so the first step is a clear picture of what you have been carrying.' },
    { when: {}, plan: 'business-checkup',
      why: 'when nothing stands out as the obvious problem, a checkup is the cheapest way to find out what is.' }
  ];

  /* ---------------------------------------------------------------
     ARRIVALS - where a link from another page opens the funnel.
     ?package= wins, then ?service=, then an older ?goal= name.
     Services missing here (cloud, government) go straight to the form.
  ---------------------------------------------------------------- */
  var arrivals = {
    packages: {
      'starter': { plan: 'online-presence' },
      'business': { plan: 'customer-actions' },
      'growth': { plan: 'business-complete' }
    },
    services: {
      'business-websites': { goal: 'grow' },
      'business-opportunity-finder': { plan: 'opportunity-list' },
      'ai-consulting': { plan: 'ai-consulting' },
      'custom-apps-ai': { plan: 'custom-app' },
      'workflow-automation': { plan: 'workflow-time-saver' },
      'process-documentation': { plan: 'process-system' },
      'work-from-anywhere': { plan: 'work-anywhere' },
      'technology-cost-cleanup': { plan: 'cost-cleanup' },
      'business-security': { plan: 'security-setup' },
      'backup-recovery': { plan: 'backup-setup' },
      'pc-performance-protection': { plan: 'pc-performance-protection' },
      'business-technology-checkup': { plan: 'business-checkup' },
      'technology-partner': { plan: 'technology-partner' }
    },
    goals: {
      'get-more-customers': { goal: 'grow' },
      'save-time': { goal: 'operate' },
      'save-money': { goal: 'operate' },
      'organize-my-business': { goal: 'operate' },
      'work-from-anywhere': { goal: 'operate' },
      'protect-my-business': { goal: 'protect' },
      'handle-it-for-me': { goal: 'operate' }
    }
  };

  function arrival(params) {
    function pick(map, key) { return Object.prototype.hasOwnProperty.call(map, key) ? map[key] : null; }
    return pick(arrivals.packages, params.get('package')) ||
           pick(arrivals.services, params.get('service')) ||
           pick(arrivals.goals, params.get('goal'));
  }

  /* ---------------------------------------------------------------
     HELPERS
  ---------------------------------------------------------------- */
  function getOutcome(id) {
    if(id==='support')id='operate';
    for (var i = 0; i < outcomes.length; i++) if (outcomes[i].id === id) return outcomes[i];
    return null;
  }

  function getPlan(id) {
    for (var i = 0; i < plans.length; i++) if (plans[i].id === id) return plans[i];
    return null;
  }

  function plansFor(goal) {
    if(goal==='support')goal='operate';
    return plans.filter(function (p) { return p.goal === goal && !p.directOnly; });
  }

  function getOption(id) {
    var o = options[id];
    if (!o) return null;
    return { id: id, label: o.label, detail: o.detail, guide: o.guide, priceNote: o.priceNote, upgrade: o.upgrade };
  }

  /** Options a plan is allowed to show. Never returns anything from
      another plan, so website options can't appear under backup. */
  function optionsFor(planId) {
    var plan = getPlan(planId);
    if (!plan) return [];
    return (plan.options || []).map(getOption).filter(Boolean);
  }

  /** True when an option id is compatible with the given plan. */
  function allows(planId, optionId) {
    var plan = getPlan(planId);
    return !!(plan && (plan.options || []).indexOf(optionId) > -1);
  }

  /**
   * Displayed price and timeline for a plan plus its enabled options.
   * Add-on prices are never summed - they are listed individually.
   */
  function pricing(planId, enabled) {
    var plan = getPlan(planId);
    if (!plan) return null;
    var price = plan.price;
    var timeline = plan.timeline;
    var includes = plan.includes;
    var rank = plan.rank || 0;
    var reason = '';

    (enabled || []).forEach(function (id) {
      var opt = options[id];
      if (!opt || !opt.upgrade || !allows(planId, id)) return;
      if (opt.upgrade.rank > rank) {
        rank = opt.upgrade.rank;
        price = opt.upgrade.price;
        timeline = opt.upgrade.timeline;
        // The inclusions have to move with the price, or the plan would
        // claim a bigger build's price against a smaller build's scope.
        includes = opt.upgrade.includes || includes;
        reason = opt.upgrade.why;
      }
    });

    var addonNotes = (enabled || []).map(function (id) {
      var opt = options[id];
      return opt && opt.priceNote && allows(planId, id)
        ? { label: opt.label, note: opt.priceNote }
        : null;
    }).filter(Boolean);

    return { price: price, timeline: timeline, includes: includes, upgradeReason: reason, addonNotes: addonNotes };
  }

  /** One primary recommendation. Never a grid of competing ones. */
  function recommend(answers) {
    answers = answers || {};
    for (var i = 0; i < rules.length; i++) {
      var rule = rules[i];
      var ok = true;
      for (var key in rule.when) {
        if (answers[key] !== rule.when[key]) { ok = false; break; }
      }
      if (ok) return { plan: getPlan(rule.plan), why: rule.why };
    }
    return { plan: getPlan('business-checkup'), why: rules[rules.length - 1].why };
  }

  /**
   * What the plan's primary action should be.
   * A checkout link is honoured only for a 'deposit' plan with a real
   * absolute URL configured. Anything else falls back to the inquiry
   * form, so a missing link can never render a fake checkout.
   */
  function resolveAction(planId) {
    var plan = getPlan(planId);
    if (!plan) return { kind: 'inquiry', label: 'Send Your Plan' };
    var link = CHECKOUT.links[planId];
    var usable = plan.checkoutMode === 'deposit' &&
                 typeof link === 'string' && /^https:\/\/\S+$/.test(link.trim());
    if (usable) {
      return { kind: 'checkout', label: plan.reserveLabel || 'Reserve Your Project', href: link.trim(), note: CHECKOUT.depositNote };
    }
    return { kind: 'inquiry', label: 'Send Your Plan' };
  }

  global.GM_FUNNEL = {
    copy: COPY,
    corePricing: corePricing,
    checkout: CHECKOUT,
    outcomes: outcomes,
    plans: plans,
    options: options,
    questions: questions,
    rules: rules,
    getOutcome: getOutcome,
    getPlan: getPlan,
    plansFor: plansFor,
    getOption: getOption,
    optionsFor: optionsFor,
    allows: allows,
    pricing: pricing,
    recommend: recommend,
    resolveAction: resolveAction,
    arrival: arrival
  };
})(window);
