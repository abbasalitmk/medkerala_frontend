abstract class AppStrings {
  const AppStrings();

  // Brand & disclaimer
  String get appName;
  String get appTagline;
  String get emergencyDisclaimer;

  // Navigation
  String get navHome;
  String get navHospitals;
  String get navBlood;
  String get navAmbulance;
  String get navProfile;
  String get navDriverHome;
  String get navDriverTrips;

  // Common actions
  String get actionContinue;
  String get actionCancel;
  String get actionConfirm;
  String get actionSave;
  String get actionRetry;
  String get actionSkip;
  String get actionSubmit;
  String get actionCall;
  String get actionDirections;
  String get actionShare;
  String get actionClose;
  String get actionDone;
  String get actionBack;
  String get actionOpenSettings;
  String get actionRefresh;
  String get actionSearch;
  String get actionFilter;
  String get actionClearAll;

  // Helplines & emergency
  String get call108;
  String get call112;
  String get helplineAmbulanceLabel;
  String get helplineEmergencyLabel;
  String get emergencyCall108Hint;
  String get tapForEmergencyHelp;
  String get sosButtonLabel;
  String get sendingSos;
  String get couldNotSendSos;
  String get iAmSafeNow;
  String get doImmediateSteps;
  String get dontAvoidSteps;
  String get suitableNearbyHospitals;
  String get requiredFacilitiesLabel;
  String get partialMatchWarning;
  String get firstAidGuidesTitle;
  String get keralaHelplinesTitle;
  String get quickEmergencyProtocols;
  String get viewAllLabel;
  String get activeSosBannerTitle;
  String get activeTripBannerTitle;
  String get triggerSosTitle;
  String get requestAmbulanceOption;
  String get notifyContactsOption;
  String get forMyselfOption;
  String get sendSosNow;
  String get cancelSosLabel;
  String get bloodBanksTab;
  String get nearbyHospitalsTitle;
  String get editProfileTitle;
  String get aboutDisclaimerTitle;
  String get tripHistoryTab;
  String get bookAmbulanceTab;

  // Modules
  String get moduleHospitalsTitle;
  String get moduleHospitalsSubtitle;
  String get moduleBloodTitle;
  String get moduleBloodSubtitle;
  String get moduleAmbulanceTitle;
  String get moduleAmbulanceSubtitle;
  String get moduleEmergencyTitle;
  String get moduleEmergencySubtitle;

  // Onboarding & Auth
  String get chooseLanguage;
  String get languageEnglish;
  String get languageMalayalam;
  String get onboardingTitle1;
  String get onboardingBody1;
  String get onboardingTitle2;
  String get onboardingBody2;
  String get onboardingTitle3;
  String get onboardingBody3;
  String get acceptDisclaimer;
  String get signInWithMobile;
  String get enterPhoneHint;
  String get enterOtpTitle;
  String get verifyOtp;
  String get resendOtp;
  String resendOtpIn(int seconds);
  String get changeNumber;
  String get useTestOtp;
  String get profileSetupTitle;
  String get fullNameLabel;
  String get districtLabel;
  String get dateOfBirthLabel;
  String get genderLabel;
  String get registerAsDonorPrompt;

  // States & offline
  String get loadingLabel;
  String get emptyResultsTitle;
  String get emptyResultsBody;
  String get offlineBannerMessage;
  String get offlineModeHint;
  String get updateRequiredTitle;
  String get updateRequiredBody;
  String get updateNow;
  String updatedAgo(String timeText);
  String get staleDataLabel;
  String distanceKm(String km);

  // Permissions
  String get permissionsTitle;
  String get locationPermissionTitle;
  String get locationPermissionBody;
  String get notificationPermissionTitle;
  String get notificationPermissionBody;
  String get allowPermissions;

  // API error codes (04_API_SPECIFICATION.md §1.1)
  String get errValidation;
  String get errInvalidState;
  String get errNotEligible;
  String get errNotAuthenticated;
  String get errTokenInvalid;
  String get errFirebaseTokenInvalid;
  String get errPermissionDenied;
  String get errSosBlocked;
  String get errAccountDisabled;
  String get errNotFound;
  String get errOfferClosed;
  String get errAlreadyResponded;
  String get errDuplicate;
  String get errActiveTripExists;
  String get errActiveSosExists;
  String get errUpgradeRequired;
  String get errThrottled;
  String get errServer;
  String get errServiceUnavailable;
  String get errNetwork;
  String get errUnknown;

  String messageForErrorCode(String code) {
    switch (code) {
      case 'VALIDATION_ERROR':
        return errValidation;
      case 'INVALID_STATE_TRANSITION':
        return errInvalidState;
      case 'NOT_ELIGIBLE':
        return errNotEligible;
      case 'NOT_AUTHENTICATED':
        return errNotAuthenticated;
      case 'TOKEN_INVALID':
        return errTokenInvalid;
      case 'FIREBASE_TOKEN_INVALID':
        return errFirebaseTokenInvalid;
      case 'PERMISSION_DENIED':
        return errPermissionDenied;
      case 'SOS_BLOCKED':
        return errSosBlocked;
      case 'ACCOUNT_DISABLED':
        return errAccountDisabled;
      case 'NOT_FOUND':
        return errNotFound;
      case 'OFFER_CLOSED':
        return errOfferClosed;
      case 'ALREADY_RESPONDED':
        return errAlreadyResponded;
      case 'DUPLICATE':
        return errDuplicate;
      case 'ACTIVE_TRIP_EXISTS':
        return errActiveTripExists;
      case 'ACTIVE_SOS_EXISTS':
        return errActiveSosExists;
      case 'UPGRADE_REQUIRED':
        return errUpgradeRequired;
      case 'THROTTLED':
        return errThrottled;
      case 'SERVER_ERROR':
        return errServer;
      case 'SERVICE_UNAVAILABLE':
        return errServiceUnavailable;
      case 'NETWORK_ERROR':
        return errNetwork;
      default:
        return errUnknown;
    }
  }
}
