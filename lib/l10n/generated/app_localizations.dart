import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('gu')
  ];

  /// No description provided for @commonSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get commonSignOut;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get commonSaving;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get commonLoading;

  /// No description provided for @languageSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSectionTitle;

  /// No description provided for @languageSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the language used across the app'**
  String get languageSectionSubtitle;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageGujarati.
  ///
  /// In en, this message translates to:
  /// **'ગુજરાતી'**
  String get languageGujarati;

  /// No description provided for @languageUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update language. Please try again.'**
  String get languageUpdateFailed;

  /// No description provided for @settingsAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccountTitle;

  /// No description provided for @settingsLanguageMenuTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageMenuTitle;

  /// No description provided for @settingsLanguageMenuSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose English or Gujarati for your account'**
  String get settingsLanguageMenuSubtitle;

  /// No description provided for @settingsRoleSuperadmin.
  ///
  /// In en, this message translates to:
  /// **'Super Admin'**
  String get settingsRoleSuperadmin;

  /// No description provided for @settingsRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get settingsRoleAdmin;

  /// No description provided for @settingsRoleTeacher.
  ///
  /// In en, this message translates to:
  /// **'Faculty Teacher'**
  String get settingsRoleTeacher;

  /// No description provided for @settingsRoleStudent.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get settingsRoleStudent;

  /// No description provided for @settingsTitleCredentials.
  ///
  /// In en, this message translates to:
  /// **'Account Credentials'**
  String get settingsTitleCredentials;

  /// No description provided for @settingsTitlePreferences.
  ///
  /// In en, this message translates to:
  /// **'User Preferences'**
  String get settingsTitlePreferences;

  /// No description provided for @settingsTitleSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & FAQ'**
  String get settingsTitleSupport;

  /// No description provided for @settingsTitleAcademicProfile.
  ///
  /// In en, this message translates to:
  /// **'Academic Profile'**
  String get settingsTitleAcademicProfile;

  /// No description provided for @settingsSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get settingsSignOutTitle;

  /// No description provided for @settingsSignOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out?'**
  String get settingsSignOutConfirm;

  /// No description provided for @settingsMenuMyProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get settingsMenuMyProfileTitle;

  /// No description provided for @settingsMenuMyProfileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'View qualifications, experience summary, and student stats'**
  String get settingsMenuMyProfileSubtitle;

  /// No description provided for @settingsMenuCredentialsTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Credentials'**
  String get settingsMenuCredentialsTitle;

  /// No description provided for @settingsMenuCredentialsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Edit name, phone number, and account access'**
  String get settingsMenuCredentialsSubtitle;

  /// No description provided for @settingsMenuPreferencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification Preferences'**
  String get settingsMenuPreferencesTitle;

  /// No description provided for @settingsMenuPreferencesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Toggle push notifications and email summaries'**
  String get settingsMenuPreferencesSubtitle;

  /// No description provided for @settingsMenuManageStudentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Students'**
  String get settingsMenuManageStudentsTitle;

  /// No description provided for @settingsMenuManageStudentsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add, edit, or import students in your classes'**
  String get settingsMenuManageStudentsSubtitle;

  /// No description provided for @settingsMenuSwitchAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch Account'**
  String get settingsMenuSwitchAccountTitle;

  /// No description provided for @settingsMenuSwitchAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Swap active session contexts instantly'**
  String get settingsMenuSwitchAccountSubtitle;

  /// No description provided for @settingsMenuHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get settingsMenuHelpTitle;

  /// No description provided for @settingsMenuHelpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'View support documents and contact administrator'**
  String get settingsMenuHelpSubtitle;

  /// No description provided for @settingsMenuPrivacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsMenuPrivacyPolicyTitle;

  /// No description provided for @settingsMenuPrivacyPolicySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read our privacy policy and data practices'**
  String get settingsMenuPrivacyPolicySubtitle;

  /// No description provided for @settingsMenuLogoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Logout Account'**
  String get settingsMenuLogoutTitle;

  /// No description provided for @settingsMenuLogoutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Terminate current active session'**
  String get settingsMenuLogoutSubtitle;

  /// No description provided for @settingsFirstName.
  ///
  /// In en, this message translates to:
  /// **'First Name'**
  String get settingsFirstName;

  /// No description provided for @settingsLastName.
  ///
  /// In en, this message translates to:
  /// **'Last Name'**
  String get settingsLastName;

  /// No description provided for @settingsPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get settingsPhoneNumber;

  /// No description provided for @settingsRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get settingsRequired;

  /// No description provided for @settingsSaveProfileChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Profile Changes'**
  String get settingsSaveProfileChanges;

  /// No description provided for @settingsProfileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get settingsProfileUpdated;

  /// No description provided for @settingsPushTitle.
  ///
  /// In en, this message translates to:
  /// **'Push Notifications'**
  String get settingsPushTitle;

  /// No description provided for @settingsPushSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Receive real-time alerts & broadcasts'**
  String get settingsPushSubtitle;

  /// No description provided for @settingsEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Email Alerts'**
  String get settingsEmailTitle;

  /// No description provided for @settingsEmailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly institutional summary reports'**
  String get settingsEmailSubtitle;

  /// No description provided for @settingsFaqTitle.
  ///
  /// In en, this message translates to:
  /// **'FAQ Support Center'**
  String get settingsFaqTitle;

  /// No description provided for @settingsFaqSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open direct ticket queries or review documentation online.'**
  String get settingsFaqSubtitle;

  /// No description provided for @settingsSystemDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'System Details'**
  String get settingsSystemDetailsTitle;

  /// No description provided for @settingsVersionText.
  ///
  /// In en, this message translates to:
  /// **'Version: 1.2.0 Premium Platform'**
  String get settingsVersionText;

  /// No description provided for @settingsTeacherFallback.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get settingsTeacherFallback;

  /// No description provided for @settingsDepartmentNotSet.
  ///
  /// In en, this message translates to:
  /// **'Department not set'**
  String get settingsDepartmentNotSet;

  /// No description provided for @settingsAssignedClasses.
  ///
  /// In en, this message translates to:
  /// **'Assigned Classes'**
  String get settingsAssignedClasses;

  /// No description provided for @settingsNoClassesAssignedYet.
  ///
  /// In en, this message translates to:
  /// **'No classes assigned yet'**
  String get settingsNoClassesAssignedYet;

  /// No description provided for @settingsClassLabel.
  ///
  /// In en, this message translates to:
  /// **'Class {cls}'**
  String settingsClassLabel(String cls);

  /// No description provided for @settingsStudentsHandled.
  ///
  /// In en, this message translates to:
  /// **'Students Handled'**
  String get settingsStudentsHandled;

  /// No description provided for @settingsResultsUploaded.
  ///
  /// In en, this message translates to:
  /// **'Results Uploaded'**
  String get settingsResultsUploaded;

  /// No description provided for @settingsHomeworksAssigned.
  ///
  /// In en, this message translates to:
  /// **'Homeworks Assigned'**
  String get settingsHomeworksAssigned;

  /// No description provided for @settingsPersonalAttendance.
  ///
  /// In en, this message translates to:
  /// **'Personal Attendance'**
  String get settingsPersonalAttendance;

  /// No description provided for @settingsProfessionalCredentials.
  ///
  /// In en, this message translates to:
  /// **'Professional Credentials'**
  String get settingsProfessionalCredentials;

  /// No description provided for @settingsNotProvided.
  ///
  /// In en, this message translates to:
  /// **'Not provided'**
  String get settingsNotProvided;

  /// No description provided for @settingsContactInformation.
  ///
  /// In en, this message translates to:
  /// **'Contact Information'**
  String get settingsContactInformation;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get navUsers;

  /// No description provided for @navChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// No description provided for @navAnnounce.
  ///
  /// In en, this message translates to:
  /// **'Announce'**
  String get navAnnounce;

  /// No description provided for @navAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccount;

  /// No description provided for @navAcademic.
  ///
  /// In en, this message translates to:
  /// **'Academic'**
  String get navAcademic;

  /// No description provided for @navStudents.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get navStudents;

  /// No description provided for @navSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get navSchedule;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get profileTitle;

  /// No description provided for @profileUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get profileUser;

  /// No description provided for @profileEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get profileEmail;

  /// No description provided for @profilePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get profilePhone;

  /// No description provided for @profileClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get profileClass;

  /// No description provided for @profileRollNumber.
  ///
  /// In en, this message translates to:
  /// **'Roll No.'**
  String get profileRollNumber;

  /// No description provided for @profileDepartment.
  ///
  /// In en, this message translates to:
  /// **'Department'**
  String get profileDepartment;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsDeleteAllTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete all notifications'**
  String get notificationsDeleteAllTooltip;

  /// No description provided for @notificationsDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all notifications?'**
  String get notificationsDeleteConfirmTitle;

  /// No description provided for @notificationsDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete all of your notifications. This cannot be undone.'**
  String get notificationsDeleteConfirmBody;

  /// No description provided for @notificationsAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up.'**
  String get notificationsAllCaughtUp;

  /// No description provided for @notificationsDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get notificationsDefaultTitle;

  /// No description provided for @notificationsDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete notifications.'**
  String get notificationsDeleteFailed;

  /// No description provided for @notificationDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification Details'**
  String get notificationDetailTitle;

  /// No description provided for @notificationDeleteSingleConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete notification?'**
  String get notificationDeleteSingleConfirmTitle;

  /// No description provided for @notificationDeleteSingleConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this notification?'**
  String get notificationDeleteSingleConfirmBody;

  /// No description provided for @notificationActionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get notificationActionOpen;

  /// No description provided for @notificationDeletedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Notification deleted.'**
  String get notificationDeletedSuccess;

  /// No description provided for @authTagline.
  ///
  /// In en, this message translates to:
  /// **'Education Management Hub'**
  String get authTagline;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authEmailOrPhone.
  ///
  /// In en, this message translates to:
  /// **'Email or Phone'**
  String get authEmailOrPhone;

  /// No description provided for @authEmailOrPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email or phone'**
  String get authEmailOrPhoneRequired;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password'**
  String get authPasswordRequired;

  /// No description provided for @authRememberMe.
  ///
  /// In en, this message translates to:
  /// **'Remember me for 30 days'**
  String get authRememberMe;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authUnsupportedRole.
  ///
  /// In en, this message translates to:
  /// **'Unsupported account role.'**
  String get authUnsupportedRole;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email/phone or password.'**
  String get authInvalidCredentials;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we\'ll send you a password reset link valid for 30 minutes.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @forgotPasswordDefaultSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password reset link sent to your email.'**
  String get forgotPasswordDefaultSuccess;

  /// No description provided for @forgotPasswordDefaultFailure.
  ///
  /// In en, this message translates to:
  /// **'Failed to send password reset request.'**
  String get forgotPasswordDefaultFailure;

  /// No description provided for @forgotPasswordNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Please check your connection.'**
  String get forgotPasswordNetworkError;

  /// No description provided for @forgotPasswordEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Registered Email Address'**
  String get forgotPasswordEmailLabel;

  /// No description provided for @forgotPasswordEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email address'**
  String get forgotPasswordEmailRequired;

  /// No description provided for @forgotPasswordSendLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get forgotPasswordSendLink;

  /// No description provided for @forgotPasswordBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get forgotPasswordBackToSignIn;

  /// No description provided for @studentDashStudentFallback.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get studentDashStudentFallback;

  /// No description provided for @studentDashGradeLabel.
  ///
  /// In en, this message translates to:
  /// **'Grade {grade}-{section}'**
  String studentDashGradeLabel(String grade, String section);

  /// No description provided for @studentDashAbsenceAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Absence Alert'**
  String get studentDashAbsenceAlertTitle;

  /// No description provided for @studentDashAbsenceDefaultSubject.
  ///
  /// In en, this message translates to:
  /// **'a class'**
  String get studentDashAbsenceDefaultSubject;

  /// No description provided for @studentDashAbsenceMessage.
  ///
  /// In en, this message translates to:
  /// **'You were marked absent today for: {details}.'**
  String studentDashAbsenceMessage(String details);

  /// No description provided for @studentDashAttendanceUpdatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance Updated'**
  String get studentDashAttendanceUpdatedTitle;

  /// No description provided for @studentDashPointsEarned.
  ///
  /// In en, this message translates to:
  /// **'{points} pts earned — keep your {days} day streak going!'**
  String studentDashPointsEarned(int points, int days);

  /// No description provided for @studentDashAttendanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get studentDashAttendanceLabel;

  /// No description provided for @studentDashRankLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Rank • {percentile}'**
  String studentDashRankLabel(String percentile);

  /// No description provided for @studentDashDayStreak.
  ///
  /// In en, this message translates to:
  /// **'Day Streak'**
  String get studentDashDayStreak;

  /// No description provided for @studentDashWeeklyConsistency.
  ///
  /// In en, this message translates to:
  /// **'Weekly Consistency'**
  String get studentDashWeeklyConsistency;

  /// No description provided for @studentDashPerformanceTrend.
  ///
  /// In en, this message translates to:
  /// **'Performance Trend'**
  String get studentDashPerformanceTrend;

  /// No description provided for @studentDashNoAttendanceYet.
  ///
  /// In en, this message translates to:
  /// **'No attendance recorded yet'**
  String get studentDashNoAttendanceYet;

  /// No description provided for @studentDashNoTestResultsYet.
  ///
  /// In en, this message translates to:
  /// **'No test results recorded yet'**
  String get studentDashNoTestResultsYet;

  /// No description provided for @studentDashActionItems.
  ///
  /// In en, this message translates to:
  /// **'Action Items'**
  String get studentDashActionItems;

  /// No description provided for @studentDashClassTests.
  ///
  /// In en, this message translates to:
  /// **'Class Tests'**
  String get studentDashClassTests;

  /// No description provided for @studentDashCabinet.
  ///
  /// In en, this message translates to:
  /// **'Cabinet'**
  String get studentDashCabinet;

  /// No description provided for @studentDashAchievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get studentDashAchievements;

  /// No description provided for @studentDashApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get studentDashApply;

  /// No description provided for @studentDashLeaveRequest.
  ///
  /// In en, this message translates to:
  /// **'Leave Request'**
  String get studentDashLeaveRequest;

  /// No description provided for @studentDashScheduleValue.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get studentDashScheduleValue;

  /// No description provided for @studentDashLectures.
  ///
  /// In en, this message translates to:
  /// **'Lectures'**
  String get studentDashLectures;

  /// No description provided for @studentDashAttendanceRankers.
  ///
  /// In en, this message translates to:
  /// **'Attendance Rankers'**
  String get studentDashAttendanceRankers;

  /// No description provided for @studentDashViewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get studentDashViewAll;

  /// No description provided for @studentDashNoClassmatesYet.
  ///
  /// In en, this message translates to:
  /// **'No classmates to rank yet'**
  String get studentDashNoClassmatesYet;

  /// No description provided for @studentDashYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get studentDashYou;

  /// No description provided for @studentDashYouBadge.
  ///
  /// In en, this message translates to:
  /// **'YOU'**
  String get studentDashYouBadge;

  /// No description provided for @studentDashNotRankedYet.
  ///
  /// In en, this message translates to:
  /// **'Not ranked yet'**
  String get studentDashNotRankedYet;

  /// No description provided for @studentDashTopPercent.
  ///
  /// In en, this message translates to:
  /// **'Top {pct}%'**
  String studentDashTopPercent(int pct);

  /// No description provided for @studentDashLegendTier.
  ///
  /// In en, this message translates to:
  /// **'Legend Tier'**
  String get studentDashLegendTier;

  /// No description provided for @studentDashEliteTier.
  ///
  /// In en, this message translates to:
  /// **'Elite Tier'**
  String get studentDashEliteTier;

  /// No description provided for @studentDashAspirantTier.
  ///
  /// In en, this message translates to:
  /// **'Aspirant Tier'**
  String get studentDashAspirantTier;

  /// No description provided for @studentDashTrendTopper.
  ///
  /// In en, this message translates to:
  /// **'Topper'**
  String get studentDashTrendTopper;

  /// No description provided for @studentDashTrendClassAvg.
  ///
  /// In en, this message translates to:
  /// **'Class Avg'**
  String get studentDashTrendClassAvg;

  /// No description provided for @studentDashTrendPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get studentDashTrendPersonal;

  /// No description provided for @attendanceTrackerTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance Tracker'**
  String get attendanceTrackerTitle;

  /// No description provided for @attendanceGeneralSubject.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get attendanceGeneralSubject;

  /// No description provided for @attendancePercentageLabel.
  ///
  /// In en, this message translates to:
  /// **'Attendance Percentage'**
  String get attendancePercentageLabel;

  /// No description provided for @attendanceCurrentRankLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Rank in Class'**
  String get attendanceCurrentRankLabel;

  /// No description provided for @attendanceDaysPresent.
  ///
  /// In en, this message translates to:
  /// **'Days Present'**
  String get attendanceDaysPresent;

  /// No description provided for @attendanceDaysAbsent.
  ///
  /// In en, this message translates to:
  /// **'Days Absent'**
  String get attendanceDaysAbsent;

  /// No description provided for @attendanceBadgeExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent Attendance'**
  String get attendanceBadgeExcellent;

  /// No description provided for @attendanceBadgePunctuality.
  ///
  /// In en, this message translates to:
  /// **'Punctuality Pro'**
  String get attendanceBadgePunctuality;

  /// No description provided for @attendanceBadgePerfectMonth.
  ///
  /// In en, this message translates to:
  /// **'Perfect Month Goal'**
  String get attendanceBadgePerfectMonth;

  /// No description provided for @attendanceMonthlyTrend.
  ///
  /// In en, this message translates to:
  /// **'Monthly Attendance Trend'**
  String get attendanceMonthlyTrend;

  /// No description provided for @attendanceNoHistoryYet.
  ///
  /// In en, this message translates to:
  /// **'No attendance history yet'**
  String get attendanceNoHistoryYet;

  /// No description provided for @attendanceSubjectPerformance.
  ///
  /// In en, this message translates to:
  /// **'Subject Performance'**
  String get attendanceSubjectPerformance;

  /// No description provided for @attendanceCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance Calendar'**
  String get attendanceCalendarTitle;

  /// No description provided for @resultsPerformanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Student Performance'**
  String get resultsPerformanceTitle;

  /// No description provided for @resultsRollLabel.
  ///
  /// In en, this message translates to:
  /// **'Roll #{rollNumber}'**
  String resultsRollLabel(String rollNumber);

  /// No description provided for @resultsGradeLabel.
  ///
  /// In en, this message translates to:
  /// **'Grade {grade}-{section}'**
  String resultsGradeLabel(String grade, String section);

  /// No description provided for @resultsCurrentRank.
  ///
  /// In en, this message translates to:
  /// **'Current Rank'**
  String get resultsCurrentRank;

  /// No description provided for @resultsAvgMarks.
  ///
  /// In en, this message translates to:
  /// **'Avg Marks'**
  String get resultsAvgMarks;

  /// No description provided for @resultsTimeframeLabel.
  ///
  /// In en, this message translates to:
  /// **'TIMEFRAME'**
  String get resultsTimeframeLabel;

  /// No description provided for @resultsRangeAllTime.
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get resultsRangeAllTime;

  /// No description provided for @resultsRangeLast30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 Days'**
  String get resultsRangeLast30;

  /// No description provided for @resultsRangeSemester.
  ///
  /// In en, this message translates to:
  /// **'Current Term / Semester'**
  String get resultsRangeSemester;

  /// No description provided for @resultsRangeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom Date Range'**
  String get resultsRangeCustom;

  /// No description provided for @resultsFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get resultsFrom;

  /// No description provided for @resultsTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get resultsTo;

  /// No description provided for @resultsLast5.
  ///
  /// In en, this message translates to:
  /// **'Last 5'**
  String get resultsLast5;

  /// No description provided for @resultsLast10.
  ///
  /// In en, this message translates to:
  /// **'Last 10'**
  String get resultsLast10;

  /// No description provided for @resultsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get resultsAll;

  /// No description provided for @resultsHighest.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get resultsHighest;

  /// No description provided for @resultsRankLabel.
  ///
  /// In en, this message translates to:
  /// **'Rank'**
  String get resultsRankLabel;

  /// No description provided for @resultsTotalTests.
  ///
  /// In en, this message translates to:
  /// **'Total Tests'**
  String get resultsTotalTests;

  /// No description provided for @resultsMarksTrend.
  ///
  /// In en, this message translates to:
  /// **'Marks Trend'**
  String get resultsMarksTrend;

  /// No description provided for @resultsYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get resultsYou;

  /// No description provided for @resultsRecentPerformance.
  ///
  /// In en, this message translates to:
  /// **'Recent Test Performance'**
  String get resultsRecentPerformance;

  /// No description provided for @resultsNoRecordsYet.
  ///
  /// In en, this message translates to:
  /// **'No test records found yet.'**
  String get resultsNoRecordsYet;

  /// No description provided for @resultsTopPercentOfClass.
  ///
  /// In en, this message translates to:
  /// **'Top {pct}% of Class'**
  String resultsTopPercentOfClass(String pct);

  /// No description provided for @achievementsCabinetTitle.
  ///
  /// In en, this message translates to:
  /// **'Achievement Cabinet'**
  String get achievementsCabinetTitle;

  /// No description provided for @achievementsPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get achievementsPoints;

  /// No description provided for @achievementsBadges.
  ///
  /// In en, this message translates to:
  /// **'Badges'**
  String get achievementsBadges;

  /// No description provided for @achievementsBadgeCabinetHeader.
  ///
  /// In en, this message translates to:
  /// **'Badge Cabinet'**
  String get achievementsBadgeCabinetHeader;

  /// No description provided for @achievementsBadgeExcellentAttendanceDesc.
  ///
  /// In en, this message translates to:
  /// **'Maintain 90%+ attendance'**
  String get achievementsBadgeExcellentAttendanceDesc;

  /// No description provided for @achievementsBadgeStreakTitle.
  ///
  /// In en, this message translates to:
  /// **'{days}-Day Streak'**
  String achievementsBadgeStreakTitle(int days);

  /// No description provided for @achievementsBadgeStreakDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep showing up consistently'**
  String get achievementsBadgeStreakDesc;

  /// No description provided for @achievementsBadgePunctualityDesc.
  ///
  /// In en, this message translates to:
  /// **'Zero late marks on record'**
  String get achievementsBadgePunctualityDesc;

  /// No description provided for @achievementsBadgePerfectMonthDesc.
  ///
  /// In en, this message translates to:
  /// **'Hit 99%+ attendance in a month'**
  String get achievementsBadgePerfectMonthDesc;

  /// No description provided for @achievementsBadgeTopPerformerTitle.
  ///
  /// In en, this message translates to:
  /// **'Top Performer'**
  String get achievementsBadgeTopPerformerTitle;

  /// No description provided for @achievementsBadgeTopPerformerDesc.
  ///
  /// In en, this message translates to:
  /// **'Average score of 90% or higher'**
  String get achievementsBadgeTopPerformerDesc;

  /// No description provided for @achievementsBadgeConsistentTitle.
  ///
  /// In en, this message translates to:
  /// **'Consistent Achiever'**
  String get achievementsBadgeConsistentTitle;

  /// No description provided for @achievementsBadgeConsistentDesc.
  ///
  /// In en, this message translates to:
  /// **'Average score of 80% or higher'**
  String get achievementsBadgeConsistentDesc;

  /// No description provided for @achievementsBadgeClassTopperTitle.
  ///
  /// In en, this message translates to:
  /// **'Class Topper'**
  String get achievementsBadgeClassTopperTitle;

  /// No description provided for @achievementsBadgeClassTopperDesc.
  ///
  /// In en, this message translates to:
  /// **'Rank #1 in your grade'**
  String get achievementsBadgeClassTopperDesc;

  /// No description provided for @achievementsBadgeLegendTitle.
  ///
  /// In en, this message translates to:
  /// **'Legend Status'**
  String get achievementsBadgeLegendTitle;

  /// No description provided for @achievementsBadgeLegendDesc.
  ///
  /// In en, this message translates to:
  /// **'Reach Legend Tier overall'**
  String get achievementsBadgeLegendDesc;

  /// No description provided for @homeworkHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Homework Hub'**
  String get homeworkHubTitle;

  /// No description provided for @homeworkLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load assigned homework assignments.'**
  String get homeworkLoadFailed;

  /// No description provided for @homeworkLinkOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open this link.'**
  String get homeworkLinkOpenFailed;

  /// No description provided for @homeworkAssignedTasksTab.
  ///
  /// In en, this message translates to:
  /// **'Assigned Tasks ({count})'**
  String homeworkAssignedTasksTab(int count);

  /// No description provided for @homeworkPastDeadlinesTab.
  ///
  /// In en, this message translates to:
  /// **'Past Deadlines ({count})'**
  String homeworkPastDeadlinesTab(int count);

  /// No description provided for @homeworkNoActive.
  ///
  /// In en, this message translates to:
  /// **'Yay! No active homework assignments assigned.'**
  String get homeworkNoActive;

  /// No description provided for @homeworkNoExpired.
  ///
  /// In en, this message translates to:
  /// **'No expired assignments.'**
  String get homeworkNoExpired;

  /// No description provided for @homeworkExpiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get homeworkExpiredLabel;

  /// No description provided for @homeworkDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get homeworkDueLabel;

  /// No description provided for @homeworkOpenReferenceLink.
  ///
  /// In en, this message translates to:
  /// **'Open Reference Link'**
  String get homeworkOpenReferenceLink;

  /// No description provided for @homeworkAttachedFiles.
  ///
  /// In en, this message translates to:
  /// **'ATTACHED FILES'**
  String get homeworkAttachedFiles;

  /// No description provided for @homeworkAttachmentFallback.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get homeworkAttachmentFallback;

  /// No description provided for @scheduleLectureCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Lecture Calendar'**
  String get scheduleLectureCalendarTitle;

  /// No description provided for @scheduleForDate.
  ///
  /// In en, this message translates to:
  /// **'Schedules for {date}'**
  String scheduleForDate(String date);

  /// No description provided for @scheduleNoLectures.
  ///
  /// In en, this message translates to:
  /// **'No lectures scheduled for this date.'**
  String get scheduleNoLectures;

  /// No description provided for @scheduleRoomLabel.
  ///
  /// In en, this message translates to:
  /// **'Room {room}'**
  String scheduleRoomLabel(String room);

  /// No description provided for @scheduleProfLabel.
  ///
  /// In en, this message translates to:
  /// **'Prof: {name}'**
  String scheduleProfLabel(String name);

  /// No description provided for @leaveRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave Request'**
  String get leaveRequestTitle;

  /// No description provided for @leaveReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a reason for your leave request.'**
  String get leaveReasonRequired;

  /// No description provided for @leaveDatesRequired.
  ///
  /// In en, this message translates to:
  /// **'Please select both start and end dates.'**
  String get leaveDatesRequired;

  /// No description provided for @leaveDateRequired.
  ///
  /// In en, this message translates to:
  /// **'Please select a date.'**
  String get leaveDateRequired;

  /// No description provided for @leaveSubmitSuccess.
  ///
  /// In en, this message translates to:
  /// **'Leave request submitted successfully!'**
  String get leaveSubmitSuccess;

  /// No description provided for @leaveSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to submit leave request.'**
  String get leaveSubmitFailed;

  /// No description provided for @leaveRequestLeaveHeader.
  ///
  /// In en, this message translates to:
  /// **'Request Leave'**
  String get leaveRequestLeaveHeader;

  /// No description provided for @leaveModeMultipleDays.
  ///
  /// In en, this message translates to:
  /// **'Multiple Days'**
  String get leaveModeMultipleDays;

  /// No description provided for @leaveModeSingleDay.
  ///
  /// In en, this message translates to:
  /// **'Single Day'**
  String get leaveModeSingleDay;

  /// No description provided for @leaveFromDate.
  ///
  /// In en, this message translates to:
  /// **'From Date'**
  String get leaveFromDate;

  /// No description provided for @leaveToDate.
  ///
  /// In en, this message translates to:
  /// **'To Date'**
  String get leaveToDate;

  /// No description provided for @leaveSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Select Date'**
  String get leaveSelectDate;

  /// No description provided for @leaveReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason for Leave'**
  String get leaveReasonLabel;

  /// No description provided for @leaveReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the reason for leave (medical, personal, family emergency, etc.)'**
  String get leaveReasonHint;

  /// No description provided for @leaveSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting...'**
  String get leaveSubmitting;

  /// No description provided for @leaveSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Submit Leave Request'**
  String get leaveSubmitButton;

  /// No description provided for @leaveHistoryHeader.
  ///
  /// In en, this message translates to:
  /// **'Leave History'**
  String get leaveHistoryHeader;

  /// No description provided for @leaveFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get leaveFilterAll;

  /// No description provided for @leaveFilterPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get leaveFilterPending;

  /// No description provided for @leaveNoRequestsFound.
  ///
  /// In en, this message translates to:
  /// **'No leave requests found.'**
  String get leaveNoRequestsFound;

  /// No description provided for @academicHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Academic Hub'**
  String get academicHubTitle;

  /// No description provided for @academicHubStudyMaterial.
  ///
  /// In en, this message translates to:
  /// **'Study Material'**
  String get academicHubStudyMaterial;

  /// No description provided for @academicHubTestsAnswerKeys.
  ///
  /// In en, this message translates to:
  /// **'Tests & Answer Keys'**
  String get academicHubTestsAnswerKeys;

  /// No description provided for @academicHubGradesResults.
  ///
  /// In en, this message translates to:
  /// **'Grades & Results'**
  String get academicHubGradesResults;

  /// No description provided for @academicHubPerformanceReports.
  ///
  /// In en, this message translates to:
  /// **'Performance Reports'**
  String get academicHubPerformanceReports;

  /// No description provided for @academicHubLectureCalendar.
  ///
  /// In en, this message translates to:
  /// **'Lecture Calendar'**
  String get academicHubLectureCalendar;

  /// No description provided for @academicHubHomework.
  ///
  /// In en, this message translates to:
  /// **'Homework'**
  String get academicHubHomework;

  /// No description provided for @studyMaterialTitle.
  ///
  /// In en, this message translates to:
  /// **'Study Material'**
  String get studyMaterialTitle;

  /// No description provided for @studyMaterialResourceOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open this resource.'**
  String get studyMaterialResourceOpenFailed;

  /// No description provided for @studyMaterialNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No study material found for your class.'**
  String get studyMaterialNoneFound;

  /// No description provided for @studyMaterialClassLabel.
  ///
  /// In en, this message translates to:
  /// **'Class {grade}'**
  String studyMaterialClassLabel(String grade);

  /// No description provided for @studyMaterialFileLabel.
  ///
  /// In en, this message translates to:
  /// **'File: {filename}'**
  String studyMaterialFileLabel(String filename);

  /// No description provided for @studyMaterialUploadedLabel.
  ///
  /// In en, this message translates to:
  /// **'Uploaded: {date}'**
  String studyMaterialUploadedLabel(String date);

  /// No description provided for @studyMaterialViewResource.
  ///
  /// In en, this message translates to:
  /// **'View Resource'**
  String get studyMaterialViewResource;

  /// No description provided for @reportsPerformanceReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Performance Reports'**
  String get reportsPerformanceReportsTitle;

  /// No description provided for @reportsExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get reportsExportPdf;

  /// No description provided for @reportsExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get reportsExportCsv;

  /// No description provided for @reportsDetailedAttendanceReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Detailed Attendance Report'**
  String get reportsDetailedAttendanceReportTitle;

  /// No description provided for @reportsTotalDays.
  ///
  /// In en, this message translates to:
  /// **'Total Days'**
  String get reportsTotalDays;

  /// No description provided for @reportsPresentDays.
  ///
  /// In en, this message translates to:
  /// **'Present Days'**
  String get reportsPresentDays;

  /// No description provided for @reportsAbsentDays.
  ///
  /// In en, this message translates to:
  /// **'Absent Days'**
  String get reportsAbsentDays;

  /// No description provided for @reportsAttendanceRate.
  ///
  /// In en, this message translates to:
  /// **'Attendance Rate'**
  String get reportsAttendanceRate;

  /// No description provided for @reportsMonthlyBreakdownHeading.
  ///
  /// In en, this message translates to:
  /// **'Monthly Breakdown'**
  String get reportsMonthlyBreakdownHeading;

  /// No description provided for @reportsColMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get reportsColMonth;

  /// No description provided for @reportsColPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get reportsColPresent;

  /// No description provided for @reportsColAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get reportsColAbsent;

  /// No description provided for @reportsColRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get reportsColRate;

  /// No description provided for @reportsGradeSectionRoll.
  ///
  /// In en, this message translates to:
  /// **'Grade {grade}-{section} • Roll #{roll}'**
  String reportsGradeSectionRoll(String grade, String section, String roll);

  /// No description provided for @reportsPeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Period: {start} - {end}'**
  String reportsPeriodLabel(String start, String end);

  /// No description provided for @testsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tests & Answer Keys'**
  String get testsTitle;

  /// No description provided for @testsOpenFileFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open this file.'**
  String get testsOpenFileFailed;

  /// No description provided for @testsNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No test keys found for your class.'**
  String get testsNoneFound;

  /// No description provided for @testsUploadedOn.
  ///
  /// In en, this message translates to:
  /// **'Uploaded on: {date}'**
  String testsUploadedOn(String date);

  /// No description provided for @testsQuestionPaper.
  ///
  /// In en, this message translates to:
  /// **'Question Paper'**
  String get testsQuestionPaper;

  /// No description provided for @testsAnswerKey.
  ///
  /// In en, this message translates to:
  /// **'Answer Key'**
  String get testsAnswerKey;

  /// No description provided for @teacherDashTotalStudents.
  ///
  /// In en, this message translates to:
  /// **'Total Students'**
  String get teacherDashTotalStudents;

  /// No description provided for @teacherDashPresentToday.
  ///
  /// In en, this message translates to:
  /// **'Present Today'**
  String get teacherDashPresentToday;

  /// No description provided for @teacherDashPresentTodayWithCaption.
  ///
  /// In en, this message translates to:
  /// **'Present Today • {caption}'**
  String teacherDashPresentTodayWithCaption(String caption);

  /// No description provided for @teacherDashAverageAttd.
  ///
  /// In en, this message translates to:
  /// **'Average Attd.'**
  String get teacherDashAverageAttd;

  /// No description provided for @teacherDashLeaveRequests.
  ///
  /// In en, this message translates to:
  /// **'Leave Requests'**
  String get teacherDashLeaveRequests;

  /// No description provided for @teacherDashAssignHomework.
  ///
  /// In en, this message translates to:
  /// **'Assign Homework'**
  String get teacherDashAssignHomework;

  /// No description provided for @teacherDashRecordMarks.
  ///
  /// In en, this message translates to:
  /// **'Record Marks'**
  String get teacherDashRecordMarks;

  /// No description provided for @teacherDashClassPerformanceOverview.
  ///
  /// In en, this message translates to:
  /// **'Class Performance Overview'**
  String get teacherDashClassPerformanceOverview;

  /// No description provided for @teacherDashWeeklyClassAttendance.
  ///
  /// In en, this message translates to:
  /// **'Weekly Class Attendance'**
  String get teacherDashWeeklyClassAttendance;

  /// No description provided for @teacherDashAcademicsPerformance.
  ///
  /// In en, this message translates to:
  /// **'Academics Performance'**
  String get teacherDashAcademicsPerformance;

  /// No description provided for @teacherDashWeeklyAttendance.
  ///
  /// In en, this message translates to:
  /// **'Weekly Attendance'**
  String get teacherDashWeeklyAttendance;

  /// No description provided for @teacherDashTodayScheduleHeader.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Class Schedule'**
  String get teacherDashTodayScheduleHeader;

  /// No description provided for @teacherDashStudentPerformers.
  ///
  /// In en, this message translates to:
  /// **'Student Performers'**
  String get teacherDashStudentPerformers;

  /// No description provided for @teacherDashTop3Students.
  ///
  /// In en, this message translates to:
  /// **'TOP 3 STUDENTS'**
  String get teacherDashTop3Students;

  /// No description provided for @teacherDashBottom3Students.
  ///
  /// In en, this message translates to:
  /// **'BOTTOM 3 STUDENTS'**
  String get teacherDashBottom3Students;

  /// No description provided for @teacherDashLowAttendance.
  ///
  /// In en, this message translates to:
  /// **'Low Attendance'**
  String get teacherDashLowAttendance;

  /// No description provided for @teacherDashOverallAttendance.
  ///
  /// In en, this message translates to:
  /// **'{pct} Overall Attendance'**
  String teacherDashOverallAttendance(String pct);

  /// No description provided for @teacherDashStatusCritical.
  ///
  /// In en, this message translates to:
  /// **'CRITICAL'**
  String get teacherDashStatusCritical;

  /// No description provided for @teacherDashStatusWarning.
  ///
  /// In en, this message translates to:
  /// **'WARNING'**
  String get teacherDashStatusWarning;

  /// No description provided for @teacherDashPresentCaption.
  ///
  /// In en, this message translates to:
  /// **'Class {classKey} · {subject}'**
  String teacherDashPresentCaption(String classKey, String subject);

  /// No description provided for @teacherAttendanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get teacherAttendanceTitle;

  /// No description provided for @teacherAttendanceModeStudents.
  ///
  /// In en, this message translates to:
  /// **'Student Attendance'**
  String get teacherAttendanceModeStudents;

  /// No description provided for @teacherAttendanceNotAssigned.
  ///
  /// In en, this message translates to:
  /// **'You are not assigned to teach {subject} in {className}.'**
  String teacherAttendanceNotAssigned(String subject, String className);

  /// No description provided for @teacherAttendanceLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading students list.'**
  String get teacherAttendanceLoadError;

  /// No description provided for @teacherAttendanceSubmitSuccess.
  ///
  /// In en, this message translates to:
  /// **'Attendance submitted successfully!'**
  String get teacherAttendanceSubmitSuccess;

  /// No description provided for @teacherAttendanceSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to submit attendance records.'**
  String get teacherAttendanceSubmitFailed;

  /// No description provided for @teacherAttendanceNoClassesAssigned.
  ///
  /// In en, this message translates to:
  /// **'No classes/subjects assigned to your profile yet.'**
  String get teacherAttendanceNoClassesAssigned;

  /// No description provided for @teacherAttendanceSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search student name or roll number...'**
  String get teacherAttendanceSearchHint;

  /// No description provided for @teacherAttendanceAlreadyTaken.
  ///
  /// In en, this message translates to:
  /// **'Attendance already taken for Class {cls} — {subject}.'**
  String teacherAttendanceAlreadyTaken(String cls, String subject);

  /// No description provided for @teacherAttendanceNoStudentsFound.
  ///
  /// In en, this message translates to:
  /// **'No students found matching filters.'**
  String get teacherAttendanceNoStudentsFound;

  /// No description provided for @teacherAttendanceAddComplaint.
  ///
  /// In en, this message translates to:
  /// **'Add complaint'**
  String get teacherAttendanceAddComplaint;

  /// No description provided for @teacherAttendanceAddComplaintCount.
  ///
  /// In en, this message translates to:
  /// **'Add complaint ({count})'**
  String teacherAttendanceAddComplaintCount(int count);

  /// No description provided for @teacherAttendancePresentLabel.
  ///
  /// In en, this message translates to:
  /// **'PRESENT'**
  String get teacherAttendancePresentLabel;

  /// No description provided for @teacherAttendanceAbsentLabel.
  ///
  /// In en, this message translates to:
  /// **'ABSENT'**
  String get teacherAttendanceAbsentLabel;

  /// No description provided for @teacherAttendanceTaken.
  ///
  /// In en, this message translates to:
  /// **'Attendance Taken'**
  String get teacherAttendanceTaken;

  /// No description provided for @teacherAttendanceSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit Attendance'**
  String get teacherAttendanceSubmit;

  /// No description provided for @teacherAttendanceCurrentRequests.
  ///
  /// In en, this message translates to:
  /// **'Current Requests'**
  String get teacherAttendanceCurrentRequests;

  /// No description provided for @teacherAttendanceApprovedRequests.
  ///
  /// In en, this message translates to:
  /// **'Approved Requests'**
  String get teacherAttendanceApprovedRequests;

  /// No description provided for @teacherAttendancePastRequests.
  ///
  /// In en, this message translates to:
  /// **'Past Requests'**
  String get teacherAttendancePastRequests;

  /// No description provided for @teacherAttendanceNoPendingLeave.
  ///
  /// In en, this message translates to:
  /// **'No pending leave requests.'**
  String get teacherAttendanceNoPendingLeave;

  /// No description provided for @teacherAttendanceNoApprovedLeave.
  ///
  /// In en, this message translates to:
  /// **'No approved leave requests.'**
  String get teacherAttendanceNoApprovedLeave;

  /// No description provided for @teacherAttendanceNoPastLeave.
  ///
  /// In en, this message translates to:
  /// **'No past leave requests.'**
  String get teacherAttendanceNoPastLeave;

  /// No description provided for @teacherAttendanceRemarksUpdated.
  ///
  /// In en, this message translates to:
  /// **'Remarks updated for {name}'**
  String teacherAttendanceRemarksUpdated(String name);

  /// No description provided for @teacherAttendanceAddComplaintTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Complaint'**
  String get teacherAttendanceAddComplaintTitle;

  /// No description provided for @teacherAttendanceComplaintsCleared.
  ///
  /// In en, this message translates to:
  /// **'Complaints cleared for {name}'**
  String teacherAttendanceComplaintsCleared(String name);

  /// No description provided for @teacherAttendanceComplaintSaved.
  ///
  /// In en, this message translates to:
  /// **'Complaint saved for {name}'**
  String teacherAttendanceComplaintSaved(String name);

  /// No description provided for @teacherAttendanceSaveComplaint.
  ///
  /// In en, this message translates to:
  /// **'Save Complaint'**
  String get teacherAttendanceSaveComplaint;

  /// No description provided for @teacherComplaintTalksInClass.
  ///
  /// In en, this message translates to:
  /// **'Talks in Class'**
  String get teacherComplaintTalksInClass;

  /// No description provided for @teacherComplaintNotAttentive.
  ///
  /// In en, this message translates to:
  /// **'Does Not Pay Attention'**
  String get teacherComplaintNotAttentive;

  /// No description provided for @teacherComplaintBadBehavior.
  ///
  /// In en, this message translates to:
  /// **'Bad Behavior'**
  String get teacherComplaintBadBehavior;

  /// No description provided for @teacherComplaintHomeworkNotDone.
  ///
  /// In en, this message translates to:
  /// **'Homework Not Done'**
  String get teacherComplaintHomeworkNotDone;

  /// No description provided for @teacherComplaintNotEnoughPractice.
  ///
  /// In en, this message translates to:
  /// **'Not Enough Practice'**
  String get teacherComplaintNotEnoughPractice;

  /// No description provided for @teacherComplaintNotesNotProper.
  ///
  /// In en, this message translates to:
  /// **'Notes Not Proper'**
  String get teacherComplaintNotesNotProper;

  /// No description provided for @teacherComplaintImproperDress.
  ///
  /// In en, this message translates to:
  /// **'Improper Dress'**
  String get teacherComplaintImproperDress;

  /// No description provided for @teacherComplaintComesLate.
  ///
  /// In en, this message translates to:
  /// **'Comes Late'**
  String get teacherComplaintComesLate;

  /// No description provided for @teacherComplaintOther.
  ///
  /// In en, this message translates to:
  /// **'Other Complaint'**
  String get teacherComplaintOther;

  /// No description provided for @teacherComplaintOtherHint.
  ///
  /// In en, this message translates to:
  /// **'Enter custom complaint...'**
  String get teacherComplaintOtherHint;

  /// No description provided for @teacherAttendanceRollClassLabel.
  ///
  /// In en, this message translates to:
  /// **'Roll #{roll} • Class {grade}-{section}'**
  String teacherAttendanceRollClassLabel(
      String roll, String grade, String section);

  /// No description provided for @teacherAttendanceAbsentSinceDays.
  ///
  /// In en, this message translates to:
  /// **'Absent since {days} days'**
  String teacherAttendanceAbsentSinceDays(int days);

  /// No description provided for @teacherAttendanceOnApprovedLeaveSince.
  ///
  /// In en, this message translates to:
  /// **'On approved leave since {date}'**
  String teacherAttendanceOnApprovedLeaveSince(String date);

  /// No description provided for @teacherAttendanceAttendanceRate.
  ///
  /// In en, this message translates to:
  /// **'ATTENDANCE RATE'**
  String get teacherAttendanceAttendanceRate;

  /// No description provided for @teacherAttendanceAcademicRank.
  ///
  /// In en, this message translates to:
  /// **'ACADEMIC RANK'**
  String get teacherAttendanceAcademicRank;

  /// No description provided for @teacherAttendanceNA.
  ///
  /// In en, this message translates to:
  /// **'N/A'**
  String get teacherAttendanceNA;

  /// No description provided for @teacherAttendanceTestsUploaded.
  ///
  /// In en, this message translates to:
  /// **'Tests Uploaded: {count}'**
  String teacherAttendanceTestsUploaded(String count);

  /// No description provided for @teacherAttendanceFamilyContactInfo.
  ///
  /// In en, this message translates to:
  /// **'Family Contact Info'**
  String get teacherAttendanceFamilyContactInfo;

  /// No description provided for @teacherAttendanceFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get teacherAttendanceFather;

  /// No description provided for @teacherAttendanceMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get teacherAttendanceMother;

  /// No description provided for @teacherAttendancePrivateNotes.
  ///
  /// In en, this message translates to:
  /// **'Teacher Private Notes'**
  String get teacherAttendancePrivateNotes;

  /// No description provided for @teacherAttendanceNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Enter notes about behavior or remedial'**
  String get teacherAttendanceNotesHint;

  /// No description provided for @teacherAttendanceSaveRemarks.
  ///
  /// In en, this message translates to:
  /// **'Save Remarks'**
  String get teacherAttendanceSaveRemarks;

  /// No description provided for @teacherLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get teacherLeaveTitle;

  /// No description provided for @teacherLeaveTabStudent.
  ///
  /// In en, this message translates to:
  /// **'Student Leaves'**
  String get teacherLeaveTabStudent;

  /// No description provided for @teacherLeaveTabApply.
  ///
  /// In en, this message translates to:
  /// **'Apply for Leave'**
  String get teacherLeaveTabApply;

  /// No description provided for @teacherLeaveNoStudentRequests.
  ///
  /// In en, this message translates to:
  /// **'No student leave requests found.'**
  String get teacherLeaveNoStudentRequests;

  /// No description provided for @teacherLeaveStudentLabel.
  ///
  /// In en, this message translates to:
  /// **'Student • {type}'**
  String teacherLeaveStudentLabel(String type);

  /// No description provided for @teacherLeaveReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get teacherLeaveReject;

  /// No description provided for @teacherLeaveApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get teacherLeaveApprove;

  /// No description provided for @teacherLeaveRequestDetails.
  ///
  /// In en, this message translates to:
  /// **'Request Details'**
  String get teacherLeaveRequestDetails;

  /// No description provided for @teacherLeaveTypeSick.
  ///
  /// In en, this message translates to:
  /// **'Sick Leave'**
  String get teacherLeaveTypeSick;

  /// No description provided for @teacherLeaveTypeCasual.
  ///
  /// In en, this message translates to:
  /// **'Casual Leave'**
  String get teacherLeaveTypeCasual;

  /// No description provided for @teacherLeaveTypeEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency Leave'**
  String get teacherLeaveTypeEmergency;

  /// No description provided for @teacherLeaveTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get teacherLeaveTypeOther;

  /// No description provided for @teacherLeaveStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get teacherLeaveStartDate;

  /// No description provided for @teacherLeaveEndDate.
  ///
  /// In en, this message translates to:
  /// **'End Date'**
  String get teacherLeaveEndDate;

  /// No description provided for @teacherLeaveReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please state your reason for leave'**
  String get teacherLeaveReasonRequired;

  /// No description provided for @teacherLeaveSelectStartFirst.
  ///
  /// In en, this message translates to:
  /// **'Please select a start date first.'**
  String get teacherLeaveSelectStartFirst;

  /// No description provided for @teacherLeaveFillAllFields.
  ///
  /// In en, this message translates to:
  /// **'Please fill all fields and select dates.'**
  String get teacherLeaveFillAllFields;

  /// No description provided for @teacherLeaveSubmitFailedConnectivity.
  ///
  /// In en, this message translates to:
  /// **'Failed to submit leave. Please check connectivity.'**
  String get teacherLeaveSubmitFailedConnectivity;

  /// No description provided for @teacherLeaveActionApproved.
  ///
  /// In en, this message translates to:
  /// **'Leave request approved.'**
  String get teacherLeaveActionApproved;

  /// No description provided for @teacherLeaveActionRejected.
  ///
  /// In en, this message translates to:
  /// **'Leave request rejected.'**
  String get teacherLeaveActionRejected;

  /// No description provided for @teacherLeaveActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update leave request.'**
  String get teacherLeaveActionFailed;

  /// No description provided for @teacherLeaveNoPastRequests.
  ///
  /// In en, this message translates to:
  /// **'No past leave requests found.'**
  String get teacherLeaveNoPastRequests;

  /// No description provided for @teacherLeaveDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration: {start} to {end}'**
  String teacherLeaveDurationLabel(String start, String end);

  /// No description provided for @teacherLeaveDateRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String teacherLeaveDateRangeLabel(String start, String end);

  /// No description provided for @teacherLeaveDefaultReason.
  ///
  /// In en, this message translates to:
  /// **'Leave Request'**
  String get teacherLeaveDefaultReason;

  /// No description provided for @teacherLeaveUnknownName.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get teacherLeaveUnknownName;

  /// No description provided for @teacherStudyMaterialUploadHeader.
  ///
  /// In en, this message translates to:
  /// **'Upload New Study Resource'**
  String get teacherStudyMaterialUploadHeader;

  /// No description provided for @teacherStudyMaterialResourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Resource Title'**
  String get teacherStudyMaterialResourceTitle;

  /// No description provided for @teacherStudyMaterialResourceTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Calculus Introduction Slides'**
  String get teacherStudyMaterialResourceTitleHint;

  /// No description provided for @teacherStudyMaterialNoClassesYet.
  ///
  /// In en, this message translates to:
  /// **'No classes yet'**
  String get teacherStudyMaterialNoClassesYet;

  /// No description provided for @teacherStudyMaterialChooseClass.
  ///
  /// In en, this message translates to:
  /// **'Choose class'**
  String get teacherStudyMaterialChooseClass;

  /// No description provided for @teacherStudyMaterialTargetClass.
  ///
  /// In en, this message translates to:
  /// **'Target Class'**
  String get teacherStudyMaterialTargetClass;

  /// No description provided for @teacherStudyMaterialNoSubjectsYet.
  ///
  /// In en, this message translates to:
  /// **'No subjects yet'**
  String get teacherStudyMaterialNoSubjectsYet;

  /// No description provided for @teacherStudyMaterialChooseSubject.
  ///
  /// In en, this message translates to:
  /// **'Choose subject'**
  String get teacherStudyMaterialChooseSubject;

  /// No description provided for @teacherStudyMaterialSubjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get teacherStudyMaterialSubjectLabel;

  /// No description provided for @teacherStudyMaterialChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose Resource File'**
  String get teacherStudyMaterialChooseFile;

  /// No description provided for @teacherStudyMaterialPasteLink.
  ///
  /// In en, this message translates to:
  /// **'Or Paste a Link'**
  String get teacherStudyMaterialPasteLink;

  /// No description provided for @teacherStudyMaterialLinkHint.
  ///
  /// In en, this message translates to:
  /// **'https://example.com/article'**
  String get teacherStudyMaterialLinkHint;

  /// No description provided for @teacherStudyMaterialFileOrLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Provide a file, a link, or both — at least one is required.'**
  String get teacherStudyMaterialFileOrLinkHint;

  /// No description provided for @teacherStudyMaterialFetchingPreview.
  ///
  /// In en, this message translates to:
  /// **'Fetching link preview...'**
  String get teacherStudyMaterialFetchingPreview;

  /// No description provided for @teacherStudyMaterialPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish Study Material'**
  String get teacherStudyMaterialPublish;

  /// No description provided for @teacherStudyMaterialTitleLinkRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a title and either choose a file or paste a link.'**
  String get teacherStudyMaterialTitleLinkRequired;

  /// No description provided for @teacherStudyMaterialClassSubjectRequired.
  ///
  /// In en, this message translates to:
  /// **'Please choose a target class and subject.'**
  String get teacherStudyMaterialClassSubjectRequired;

  /// No description provided for @teacherStudyMaterialUploadSuccess.
  ///
  /// In en, this message translates to:
  /// **'Study material uploaded successfully!'**
  String get teacherStudyMaterialUploadSuccess;

  /// No description provided for @teacherStudyMaterialUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to upload material.'**
  String get teacherStudyMaterialUploadFailed;

  /// No description provided for @teacherStudyMaterialAvailableResources.
  ///
  /// In en, this message translates to:
  /// **'Available Resources'**
  String get teacherStudyMaterialAvailableResources;

  /// No description provided for @teacherStudyMaterialNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No study material found.'**
  String get teacherStudyMaterialNoneFound;

  /// No description provided for @teacherStudyMaterialDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get teacherStudyMaterialDownload;

  /// No description provided for @teacherTestsPublishHeader.
  ///
  /// In en, this message translates to:
  /// **'Publish Question Papers / Keys'**
  String get teacherTestsPublishHeader;

  /// No description provided for @teacherTestsTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Test Title'**
  String get teacherTestsTestTitle;

  /// No description provided for @teacherTestsTestTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Physics Midterm Examination'**
  String get teacherTestsTestTitleHint;

  /// No description provided for @teacherTestsQuestionPaperOptional.
  ///
  /// In en, this message translates to:
  /// **'Question Paper (optional)'**
  String get teacherTestsQuestionPaperOptional;

  /// No description provided for @teacherTestsAnswerKeyOptional.
  ///
  /// In en, this message translates to:
  /// **'Answer Key (optional)'**
  String get teacherTestsAnswerKeyOptional;

  /// No description provided for @teacherTestsUploadButton.
  ///
  /// In en, this message translates to:
  /// **'Upload Test & Keys'**
  String get teacherTestsUploadButton;

  /// No description provided for @teacherTestsTitleFileRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title and choose at least one file.'**
  String get teacherTestsTitleFileRequired;

  /// No description provided for @teacherTestsPublishSuccess.
  ///
  /// In en, this message translates to:
  /// **'Test & keys published successfully!'**
  String get teacherTestsPublishSuccess;

  /// No description provided for @teacherTestsPublishFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to publish test.'**
  String get teacherTestsPublishFailed;

  /// No description provided for @teacherTestsPapersKeysHeader.
  ///
  /// In en, this message translates to:
  /// **'Test Papers & Answer Keys'**
  String get teacherTestsPapersKeysHeader;

  /// No description provided for @teacherTestsNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No test keys found.'**
  String get teacherTestsNoneFound;

  /// No description provided for @teacherHomeworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Homework Assignments'**
  String get teacherHomeworkTitle;

  /// No description provided for @teacherHomeworkPickerFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the picker. Please try again.'**
  String get teacherHomeworkPickerFailed;

  /// No description provided for @teacherHomeworkTitleDateRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a title and select a due date.'**
  String get teacherHomeworkTitleDateRequired;

  /// No description provided for @teacherHomeworkAttachmentUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to upload attachment(s). Please try again.'**
  String get teacherHomeworkAttachmentUploadFailed;

  /// No description provided for @teacherHomeworkUpdateSuccess.
  ///
  /// In en, this message translates to:
  /// **'Homework updated successfully!'**
  String get teacherHomeworkUpdateSuccess;

  /// No description provided for @teacherHomeworkAssignSuccess.
  ///
  /// In en, this message translates to:
  /// **'Homework assigned successfully!'**
  String get teacherHomeworkAssignSuccess;

  /// No description provided for @teacherHomeworkUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update homework.'**
  String get teacherHomeworkUpdateFailed;

  /// No description provided for @teacherHomeworkAssignFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to assign homework.'**
  String get teacherHomeworkAssignFailed;

  /// No description provided for @teacherHomeworkDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Assignment'**
  String get teacherHomeworkDeleteTitle;

  /// No description provided for @teacherHomeworkDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this homework assignment?'**
  String get teacherHomeworkDeleteConfirm;

  /// No description provided for @teacherHomeworkDeletedMsg.
  ///
  /// In en, this message translates to:
  /// **'Assignment deleted.'**
  String get teacherHomeworkDeletedMsg;

  /// No description provided for @teacherHomeworkDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete assignment.'**
  String get teacherHomeworkDeleteFailed;

  /// No description provided for @teacherHomeworkLoadedToForm.
  ///
  /// In en, this message translates to:
  /// **'Loaded assignment parameters to form.'**
  String get teacherHomeworkLoadedToForm;

  /// No description provided for @teacherHomeworkNoAssignmentPrereq.
  ///
  /// In en, this message translates to:
  /// **'You need at least one assigned class and subject before assigning homework.'**
  String get teacherHomeworkNoAssignmentPrereq;

  /// No description provided for @teacherHomeworkActiveTab.
  ///
  /// In en, this message translates to:
  /// **'Active ({count})'**
  String teacherHomeworkActiveTab(int count);

  /// No description provided for @teacherHomeworkPastTab.
  ///
  /// In en, this message translates to:
  /// **'Past ({count})'**
  String teacherHomeworkPastTab(int count);

  /// No description provided for @teacherHomeworkNoActiveAssigned.
  ///
  /// In en, this message translates to:
  /// **'No active homework assigned.'**
  String get teacherHomeworkNoActiveAssigned;

  /// No description provided for @teacherHomeworkNoExpiredFound.
  ///
  /// In en, this message translates to:
  /// **'No expired assignments found.'**
  String get teacherHomeworkNoExpiredFound;

  /// No description provided for @teacherHomeworkEditHeader.
  ///
  /// In en, this message translates to:
  /// **'Edit Homework'**
  String get teacherHomeworkEditHeader;

  /// No description provided for @teacherHomeworkClassLabel.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get teacherHomeworkClassLabel;

  /// No description provided for @teacherHomeworkTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Homework Title'**
  String get teacherHomeworkTitleLabel;

  /// No description provided for @teacherHomeworkTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Calculus Practice Set 4'**
  String get teacherHomeworkTitleHint;

  /// No description provided for @teacherHomeworkDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get teacherHomeworkDescriptionLabel;

  /// No description provided for @teacherHomeworkDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Provide description of questions or materials to refer...'**
  String get teacherHomeworkDescriptionHint;

  /// No description provided for @teacherHomeworkDueDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Due Date'**
  String get teacherHomeworkDueDateLabel;

  /// No description provided for @teacherHomeworkSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get teacherHomeworkSelectDate;

  /// No description provided for @teacherHomeworkReferenceLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Reference Link / URL (Optional)'**
  String get teacherHomeworkReferenceLinkLabel;

  /// No description provided for @teacherHomeworkReferenceLinkHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. https://docs.google.com/...'**
  String get teacherHomeworkReferenceLinkHint;

  /// No description provided for @teacherHomeworkAttachmentsOptional.
  ///
  /// In en, this message translates to:
  /// **'ATTACHMENTS (OPTIONAL)'**
  String get teacherHomeworkAttachmentsOptional;

  /// No description provided for @teacherHomeworkDocument.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get teacherHomeworkDocument;

  /// No description provided for @teacherHomeworkGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get teacherHomeworkGallery;

  /// No description provided for @teacherHomeworkUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get teacherHomeworkUploading;

  /// No description provided for @teacherHomeworkUpdateButton.
  ///
  /// In en, this message translates to:
  /// **'Update Homework'**
  String get teacherHomeworkUpdateButton;

  /// No description provided for @teacherHomeworkNoOptionsYet.
  ///
  /// In en, this message translates to:
  /// **'No {label} yet'**
  String teacherHomeworkNoOptionsYet(String label);

  /// No description provided for @teacherHomeworkGradeSectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Grade {grade} • Sec {section}'**
  String teacherHomeworkGradeSectionLabel(String grade, String section);

  /// No description provided for @teacherHomeworkEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get teacherHomeworkEdit;

  /// No description provided for @teacherHomeworkReuse.
  ///
  /// In en, this message translates to:
  /// **'Reuse'**
  String get teacherHomeworkReuse;

  /// No description provided for @teacherMarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Record Marks'**
  String get teacherMarksTitle;

  /// No description provided for @teacherMarksTestTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a test title.'**
  String get teacherMarksTestTitleRequired;

  /// No description provided for @teacherMarksMarksRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter marks for at least one student.'**
  String get teacherMarksMarksRequired;

  /// No description provided for @teacherMarksRecordedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Scores recorded successfully for {count} students!'**
  String teacherMarksRecordedSuccess(int count);

  /// No description provided for @teacherMarksRecordFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to record scores.'**
  String get teacherMarksRecordFailed;

  /// No description provided for @teacherMarksTestTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Test Title'**
  String get teacherMarksTestTitleLabel;

  /// No description provided for @teacherMarksTestTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Unit Test 3'**
  String get teacherMarksTestTitleHint;

  /// No description provided for @teacherMarksTotalMarksLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Marks'**
  String get teacherMarksTotalMarksLabel;

  /// No description provided for @teacherMarksTestDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Test Date'**
  String get teacherMarksTestDateLabel;

  /// No description provided for @teacherMarksClassAvg.
  ///
  /// In en, this message translates to:
  /// **'Class Avg'**
  String get teacherMarksClassAvg;

  /// No description provided for @teacherMarksCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get teacherMarksCompleted;

  /// No description provided for @teacherMarksClassRosterHeader.
  ///
  /// In en, this message translates to:
  /// **'Class Roster'**
  String get teacherMarksClassRosterHeader;

  /// No description provided for @teacherMarksNoStudentsEnrolled.
  ///
  /// In en, this message translates to:
  /// **'No students in Class {cls} are enrolled in {subject}.'**
  String teacherMarksNoStudentsEnrolled(String cls, String subject);

  /// No description provided for @teacherMarksPublishing.
  ///
  /// In en, this message translates to:
  /// **'Publishing...'**
  String get teacherMarksPublishing;

  /// No description provided for @teacherMarksPublishResults.
  ///
  /// In en, this message translates to:
  /// **'Publish Results'**
  String get teacherMarksPublishResults;

  /// No description provided for @teacherMarksRecentTestsHeader.
  ///
  /// In en, this message translates to:
  /// **'Recent Tests for This Class'**
  String get teacherMarksRecentTestsHeader;

  /// No description provided for @teacherMarksSubmissionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} submissions'**
  String teacherMarksSubmissionsCount(int count);

  /// No description provided for @teacherMarksAvgSuffix.
  ///
  /// In en, this message translates to:
  /// **'{pct}% avg'**
  String teacherMarksAvgSuffix(String pct);

  /// No description provided for @teacherScheduleNoClassesAssigned.
  ///
  /// In en, this message translates to:
  /// **'No classes assigned to you yet.'**
  String get teacherScheduleNoClassesAssigned;

  /// No description provided for @teacherScheduleEditLecture.
  ///
  /// In en, this message translates to:
  /// **'Edit Lecture'**
  String get teacherScheduleEditLecture;

  /// No description provided for @teacherScheduleAddLecture.
  ///
  /// In en, this message translates to:
  /// **'Add Lecture'**
  String get teacherScheduleAddLecture;

  /// No description provided for @teacherScheduleLectureTitle.
  ///
  /// In en, this message translates to:
  /// **'Lecture Title'**
  String get teacherScheduleLectureTitle;

  /// No description provided for @teacherScheduleStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Start: {time}'**
  String teacherScheduleStartLabel(String time);

  /// No description provided for @teacherScheduleEndLabel.
  ///
  /// In en, this message translates to:
  /// **'End: {time}'**
  String teacherScheduleEndLabel(String time);

  /// No description provided for @teacherScheduleRoomOptional.
  ///
  /// In en, this message translates to:
  /// **'Room (optional)'**
  String get teacherScheduleRoomOptional;

  /// No description provided for @teacherScheduleSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get teacherScheduleSaveChanges;

  /// No description provided for @teacherScheduleScheduleLecture.
  ///
  /// In en, this message translates to:
  /// **'Schedule Lecture'**
  String get teacherScheduleScheduleLecture;

  /// No description provided for @teacherScheduleAddEvent.
  ///
  /// In en, this message translates to:
  /// **'Add Event'**
  String get teacherScheduleAddEvent;

  /// No description provided for @teacherScheduleNeedClassSubject.
  ///
  /// In en, this message translates to:
  /// **'You need at least one assigned class and subject before scheduling a lecture.'**
  String get teacherScheduleNeedClassSubject;

  /// No description provided for @teacherStudentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Students'**
  String get teacherStudentsTitle;

  /// No description provided for @teacherStudentsTabAdd.
  ///
  /// In en, this message translates to:
  /// **'Add Students'**
  String get teacherStudentsTabAdd;

  /// No description provided for @teacherStudentsTabManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get teacherStudentsTabManage;

  /// No description provided for @teacherStudentsTabImport.
  ///
  /// In en, this message translates to:
  /// **'Import Students'**
  String get teacherStudentsTabImport;

  /// No description provided for @teacherStudentsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get teacherStudentsConfirmTitle;

  /// No description provided for @teacherStudentsDeleteSelectedConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} selected student(s)? This cannot be undone.'**
  String teacherStudentsDeleteSelectedConfirm(int count);

  /// No description provided for @teacherStudentsDeleteOneConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this student? This cannot be undone.'**
  String get teacherStudentsDeleteOneConfirm;

  /// No description provided for @teacherStudentsDeletedSelected.
  ///
  /// In en, this message translates to:
  /// **'Deleted {count} student(s).'**
  String teacherStudentsDeletedSelected(int count);

  /// No description provided for @teacherStudentsDeleteSomeFailed.
  ///
  /// In en, this message translates to:
  /// **'Some students could not be deleted.'**
  String get teacherStudentsDeleteSomeFailed;

  /// No description provided for @teacherStudentsDeletedOne.
  ///
  /// In en, this message translates to:
  /// **'Student deleted.'**
  String get teacherStudentsDeletedOne;

  /// No description provided for @teacherStudentsDeleteOneFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete student.'**
  String get teacherStudentsDeleteOneFailed;

  /// No description provided for @teacherStudentsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Student updated.'**
  String get teacherStudentsUpdated;

  /// No description provided for @teacherStudentsUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update student.'**
  String get teacherStudentsUpdateFailed;

  /// No description provided for @teacherStudentsAddedSelected.
  ///
  /// In en, this message translates to:
  /// **'Added {count} student(s) to your roster.'**
  String teacherStudentsAddedSelected(int count);

  /// No description provided for @teacherStudentsAddSomeFailed.
  ///
  /// In en, this message translates to:
  /// **'Some students could not be added.'**
  String get teacherStudentsAddSomeFailed;

  /// No description provided for @teacherStudentsFirstNameRequired.
  ///
  /// In en, this message translates to:
  /// **'First name is required.'**
  String get teacherStudentsFirstNameRequired;

  /// No description provided for @teacherStudentsLastNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Last name is required.'**
  String get teacherStudentsLastNameRequired;

  /// No description provided for @teacherStudentsPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Phone number is required.'**
  String get teacherStudentsPhoneRequired;

  /// No description provided for @teacherStudentsRollRequired.
  ///
  /// In en, this message translates to:
  /// **'Roll number is required.'**
  String get teacherStudentsRollRequired;

  /// No description provided for @teacherStudentsAddedOne.
  ///
  /// In en, this message translates to:
  /// **'Added {first} {last}.'**
  String teacherStudentsAddedOne(String first, String last);

  /// No description provided for @teacherStudentsAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to add student.'**
  String get teacherStudentsAddFailed;

  /// No description provided for @teacherStudentsNoValidRows.
  ///
  /// In en, this message translates to:
  /// **'No valid student rows found in that file. Make sure it has recognizable headers like \'First Name\', \'Last Name\', and \'Roll Number\'.'**
  String get teacherStudentsNoValidRows;

  /// No description provided for @teacherStudentsParseFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to parse file. Please check the format and try again.'**
  String get teacherStudentsParseFailed;

  /// No description provided for @teacherStudentsImportedCount.
  ///
  /// In en, this message translates to:
  /// **'Imported {success} of {total} student(s).'**
  String teacherStudentsImportedCount(int success, int total);

  /// No description provided for @teacherStudentsBulkImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Bulk import failed.'**
  String get teacherStudentsBulkImportFailed;

  /// No description provided for @teacherStudentsClassesLabel.
  ///
  /// In en, this message translates to:
  /// **'Classes: {list}'**
  String teacherStudentsClassesLabel(String list);

  /// No description provided for @teacherStudentsDeleteCount.
  ///
  /// In en, this message translates to:
  /// **'Delete ({count})'**
  String teacherStudentsDeleteCount(int count);

  /// No description provided for @teacherStudentsNoneInClassSubject.
  ///
  /// In en, this message translates to:
  /// **'No students in your class/subject yet — add new students or import existing ones.'**
  String get teacherStudentsNoneInClassSubject;

  /// No description provided for @teacherStudentsRollGradeSubjects.
  ///
  /// In en, this message translates to:
  /// **'Roll #{roll} • {grade}-{section} • {subjects}'**
  String teacherStudentsRollGradeSubjects(
      String roll, String grade, String section, String subjects);

  /// No description provided for @teacherStudentsImportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Students in your classes not yet in your subject roster.'**
  String get teacherStudentsImportSubtitle;

  /// No description provided for @teacherStudentsAdding.
  ///
  /// In en, this message translates to:
  /// **'Adding...'**
  String get teacherStudentsAdding;

  /// No description provided for @teacherStudentsAddCount.
  ///
  /// In en, this message translates to:
  /// **'Add ({count})'**
  String teacherStudentsAddCount(int count);

  /// No description provided for @teacherStudentsNoneToImport.
  ///
  /// In en, this message translates to:
  /// **'No students left to import — everyone in your assigned classes is already in your subject roster.'**
  String get teacherStudentsNoneToImport;

  /// No description provided for @teacherStudentsClassGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Class {classKey}'**
  String teacherStudentsClassGroupLabel(String classKey);

  /// No description provided for @teacherStudentsSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get teacherStudentsSelectAll;

  /// No description provided for @teacherStudentsAddedBySuffix.
  ///
  /// In en, this message translates to:
  /// **' • Added by {name}'**
  String teacherStudentsAddedBySuffix(String name);

  /// No description provided for @teacherStudentsAddAStudent.
  ///
  /// In en, this message translates to:
  /// **'Add a Student'**
  String get teacherStudentsAddAStudent;

  /// No description provided for @teacherStudentsAddAStudentDesc.
  ///
  /// In en, this message translates to:
  /// **'Create a single new student in one of your assigned classes'**
  String get teacherStudentsAddAStudentDesc;

  /// No description provided for @teacherStudentsFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get teacherStudentsFirstName;

  /// No description provided for @teacherStudentsLastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get teacherStudentsLastName;

  /// No description provided for @teacherStudentsEmailOptional.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get teacherStudentsEmailOptional;

  /// No description provided for @teacherStudentsPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get teacherStudentsPhone;

  /// No description provided for @teacherStudentsPasswordOptionalDesc.
  ///
  /// In en, this message translates to:
  /// **'Password (optional — defaults to phone/roll no.)'**
  String get teacherStudentsPasswordOptionalDesc;

  /// No description provided for @teacherStudentsRollNumber.
  ///
  /// In en, this message translates to:
  /// **'Roll number'**
  String get teacherStudentsRollNumber;

  /// No description provided for @teacherStudentsRollOptional.
  ///
  /// In en, this message translates to:
  /// **'Roll Number (optional)'**
  String get teacherStudentsRollOptional;

  /// No description provided for @teacherStudentsFatherOptional.
  ///
  /// In en, this message translates to:
  /// **'Father\'s name (optional)'**
  String get teacherStudentsFatherOptional;

  /// No description provided for @teacherStudentsMotherOptional.
  ///
  /// In en, this message translates to:
  /// **'Mother\'s name (optional)'**
  String get teacherStudentsMotherOptional;

  /// No description provided for @teacherStudentsParentGuardian.
  ///
  /// In en, this message translates to:
  /// **'Parent / Guardian Name (optional)'**
  String get teacherStudentsParentGuardian;

  /// No description provided for @teacherStudentsAddStudentButton.
  ///
  /// In en, this message translates to:
  /// **'Add Student'**
  String get teacherStudentsAddStudentButton;

  /// No description provided for @teacherStudentsBulkUploadHeader.
  ///
  /// In en, this message translates to:
  /// **'Bulk Upload via CSV'**
  String get teacherStudentsBulkUploadHeader;

  /// No description provided for @teacherStudentsBulkUploadDesc.
  ///
  /// In en, this message translates to:
  /// **'Export Excel sheets as CSV before uploading'**
  String get teacherStudentsBulkUploadDesc;

  /// No description provided for @teacherStudentsChooseCsv.
  ///
  /// In en, this message translates to:
  /// **'Choose CSV File'**
  String get teacherStudentsChooseCsv;

  /// No description provided for @teacherStudentsRowsParsed.
  ///
  /// In en, this message translates to:
  /// **'{count} rows parsed'**
  String teacherStudentsRowsParsed(int count);

  /// No description provided for @teacherStudentsImportCount.
  ///
  /// In en, this message translates to:
  /// **'Import ({count})'**
  String teacherStudentsImportCount(int count);

  /// No description provided for @teacherStudentsImporting.
  ///
  /// In en, this message translates to:
  /// **'Importing...'**
  String get teacherStudentsImporting;

  /// No description provided for @teacherStudentsRowSummary.
  ///
  /// In en, this message translates to:
  /// **'{first} {last} • Roll #{roll} • {grade}-{section}'**
  String teacherStudentsRowSummary(
      String first, String last, String roll, String grade, String section);

  /// No description provided for @teacherStudentsRowAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get teacherStudentsRowAdded;

  /// No description provided for @teacherStudentsRowFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get teacherStudentsRowFailed;

  /// No description provided for @teacherStudentsPhoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone (optional)'**
  String get teacherStudentsPhoneOptional;

  /// No description provided for @teacherStudentsPasswordDefaultRoll.
  ///
  /// In en, this message translates to:
  /// **'Password (defaults to roll no.)'**
  String get teacherStudentsPasswordDefaultRoll;

  /// No description provided for @teacherStudentsEditStudent.
  ///
  /// In en, this message translates to:
  /// **'Edit Student'**
  String get teacherStudentsEditStudent;

  /// No description provided for @teacherStudentsAddStudents.
  ///
  /// In en, this message translates to:
  /// **'Add Student(s)'**
  String get teacherStudentsAddStudents;

  /// No description provided for @teacherStudentsAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Add another'**
  String get teacherStudentsAddAnother;

  /// No description provided for @teacherStudentsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get teacherStudentsSaving;

  /// No description provided for @teacherStudentsAddNStudents.
  ///
  /// In en, this message translates to:
  /// **'Add {count} Student(s)'**
  String teacherStudentsAddNStudents(int count);

  /// No description provided for @teacherReportsNoAssignments.
  ///
  /// In en, this message translates to:
  /// **'No classes or subjects are assigned to your profile yet.'**
  String get teacherReportsNoAssignments;

  /// No description provided for @teacherReportsClassSubjectHeader.
  ///
  /// In en, this message translates to:
  /// **'Class & Subject'**
  String get teacherReportsClassSubjectHeader;

  /// No description provided for @teacherReportsYourClasses.
  ///
  /// In en, this message translates to:
  /// **'YOUR CLASSES'**
  String get teacherReportsYourClasses;

  /// No description provided for @teacherReportsYourSubjects.
  ///
  /// In en, this message translates to:
  /// **'YOUR SUBJECTS'**
  String get teacherReportsYourSubjects;

  /// No description provided for @teacherReportsClassReports.
  ///
  /// In en, this message translates to:
  /// **'Class Reports'**
  String get teacherReportsClassReports;

  /// No description provided for @teacherReportsClassSubjectLine.
  ///
  /// In en, this message translates to:
  /// **'Class {cls} — {subject}'**
  String teacherReportsClassSubjectLine(String cls, String subject);

  /// No description provided for @teacherReportsDetailedClassReport.
  ///
  /// In en, this message translates to:
  /// **'Detailed Class Report'**
  String get teacherReportsDetailedClassReport;

  /// No description provided for @teacherReportsIndividualReports.
  ///
  /// In en, this message translates to:
  /// **'Individual Reports'**
  String get teacherReportsIndividualReports;

  /// No description provided for @teacherReportsIndividualReportsDesc.
  ///
  /// In en, this message translates to:
  /// **'Generate a detailed report for a specific student'**
  String get teacherReportsIndividualReportsDesc;

  /// No description provided for @teacherReportsFeaturesHeader.
  ///
  /// In en, this message translates to:
  /// **'FEATURES'**
  String get teacherReportsFeaturesHeader;

  /// No description provided for @teacherReportsFeature1.
  ///
  /// In en, this message translates to:
  /// **'Monthly attendance breakdown'**
  String get teacherReportsFeature1;

  /// No description provided for @teacherReportsFeature2.
  ///
  /// In en, this message translates to:
  /// **'Visual attendance pattern'**
  String get teacherReportsFeature2;

  /// No description provided for @teacherReportsFeature3.
  ///
  /// In en, this message translates to:
  /// **'Test results & subject scores'**
  String get teacherReportsFeature3;

  /// No description provided for @teacherReportsFeature4.
  ///
  /// In en, this message translates to:
  /// **'Parent contact information'**
  String get teacherReportsFeature4;

  /// No description provided for @teacherReportsFeature5.
  ///
  /// In en, this message translates to:
  /// **'Attendance alerts & recommendations'**
  String get teacherReportsFeature5;

  /// No description provided for @teacherReportsStudentReportButton.
  ///
  /// In en, this message translates to:
  /// **'Student Report'**
  String get teacherReportsStudentReportButton;

  /// No description provided for @teacherReportsClassReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Class Report — Class {cls} ({subject})'**
  String teacherReportsClassReportTitle(String cls, String subject);

  /// No description provided for @teacherReportsSchoolDays.
  ///
  /// In en, this message translates to:
  /// **'School Days'**
  String get teacherReportsSchoolDays;

  /// No description provided for @teacherReportsTestsRecorded.
  ///
  /// In en, this message translates to:
  /// **'Tests Recorded'**
  String get teacherReportsTestsRecorded;

  /// No description provided for @teacherReportsTestAverage.
  ///
  /// In en, this message translates to:
  /// **'Test Average'**
  String get teacherReportsTestAverage;

  /// No description provided for @teacherReportsAttendanceHeading.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get teacherReportsAttendanceHeading;

  /// No description provided for @teacherReportsColStudent.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get teacherReportsColStudent;

  /// No description provided for @teacherReportsTestResultsHeading.
  ///
  /// In en, this message translates to:
  /// **'Test Results'**
  String get teacherReportsTestResultsHeading;

  /// No description provided for @teacherReportsColTestsTaken.
  ///
  /// In en, this message translates to:
  /// **'Tests Taken'**
  String get teacherReportsColTestsTaken;

  /// No description provided for @teacherReportsColAverageScore.
  ///
  /// In en, this message translates to:
  /// **'Average Score'**
  String get teacherReportsColAverageScore;

  /// No description provided for @teacherReportsAttendanceDistribution.
  ///
  /// In en, this message translates to:
  /// **'Attendance Distribution'**
  String get teacherReportsAttendanceDistribution;

  /// No description provided for @teacherReportsExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get teacherReportsExcellent;

  /// No description provided for @teacherReportsGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get teacherReportsGood;

  /// No description provided for @teacherReportsAttention.
  ///
  /// In en, this message translates to:
  /// **'Attention'**
  String get teacherReportsAttention;

  /// No description provided for @teacherReportsTestResultsSubject.
  ///
  /// In en, this message translates to:
  /// **'Test Results — {subject}'**
  String teacherReportsTestResultsSubject(String subject);

  /// No description provided for @teacherReportsNoTestResultsClass.
  ///
  /// In en, this message translates to:
  /// **'No test results recorded yet for this class/subject.'**
  String get teacherReportsNoTestResultsClass;

  /// No description provided for @teacherReportsClassAverage.
  ///
  /// In en, this message translates to:
  /// **'Class Average'**
  String get teacherReportsClassAverage;

  /// No description provided for @teacherReportsAttendancePerformance.
  ///
  /// In en, this message translates to:
  /// **'Class {cls} Attendance Performance'**
  String teacherReportsAttendancePerformance(String cls);

  /// No description provided for @teacherReportsNoStudentsForClass.
  ///
  /// In en, this message translates to:
  /// **'No students found for this class.'**
  String get teacherReportsNoStudentsForClass;

  /// No description provided for @teacherReportsCalendarHeading.
  ///
  /// In en, this message translates to:
  /// **'Class Attendance Calendar'**
  String get teacherReportsCalendarHeading;

  /// No description provided for @teacherReportsCalendarHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any date to view student attendance status for that date'**
  String get teacherReportsCalendarHint;

  /// No description provided for @teacherReportsHighLegend.
  ///
  /// In en, this message translates to:
  /// **'High (≥85%)'**
  String get teacherReportsHighLegend;

  /// No description provided for @teacherReportsModerateLegend.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get teacherReportsModerateLegend;

  /// No description provided for @teacherReportsLowLegend.
  ///
  /// In en, this message translates to:
  /// **'Low (<60%)'**
  String get teacherReportsLowLegend;

  /// No description provided for @teacherReportsNoRecordLegend.
  ///
  /// In en, this message translates to:
  /// **'No Record'**
  String get teacherReportsNoRecordLegend;

  /// No description provided for @teacherReportsAttendanceDateTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance — {date}'**
  String teacherReportsAttendanceDateTitle(String date);

  /// No description provided for @teacherReportsPresentWord.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get teacherReportsPresentWord;

  /// No description provided for @teacherReportsAbsentWord.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get teacherReportsAbsentWord;

  /// No description provided for @teacherReportsOnLeaveWord.
  ///
  /// In en, this message translates to:
  /// **'On Leave'**
  String get teacherReportsOnLeaveWord;

  /// No description provided for @teacherReportsNoRecordWord.
  ///
  /// In en, this message translates to:
  /// **'No Record'**
  String get teacherReportsNoRecordWord;

  /// No description provided for @teacherReportsStudentRosterHeader.
  ///
  /// In en, this message translates to:
  /// **'STUDENT ROSTER'**
  String get teacherReportsStudentRosterHeader;

  /// No description provided for @teacherReportsNoStudentsInClass.
  ///
  /// In en, this message translates to:
  /// **'No students in this class.'**
  String get teacherReportsNoStudentsInClass;

  /// No description provided for @teacherReportsTestsCountSuffix.
  ///
  /// In en, this message translates to:
  /// **'{count} test(s) taken'**
  String teacherReportsTestsCountSuffix(int count);

  /// No description provided for @teacherReportsDaysPresentSuffix.
  ///
  /// In en, this message translates to:
  /// **'{present}/{total} days present'**
  String teacherReportsDaysPresentSuffix(int present, int total);

  /// No description provided for @teacherReportsAttendanceBelow75.
  ///
  /// In en, this message translates to:
  /// **'Attendance below 75%. Consider a parent meeting.'**
  String get teacherReportsAttendanceBelow75;

  /// No description provided for @teacherReportsIndividualStudentReport.
  ///
  /// In en, this message translates to:
  /// **'Individual Student Report'**
  String get teacherReportsIndividualStudentReport;

  /// No description provided for @teacherReportsIndividualReportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance & test results for a specific student'**
  String get teacherReportsIndividualReportSubtitle;

  /// No description provided for @teacherReportsStandardLabel.
  ///
  /// In en, this message translates to:
  /// **'STANDARD'**
  String get teacherReportsStandardLabel;

  /// No description provided for @teacherReportsStandardValue.
  ///
  /// In en, this message translates to:
  /// **'Standard {std}'**
  String teacherReportsStandardValue(String std);

  /// No description provided for @teacherReportsSubjectLabel.
  ///
  /// In en, this message translates to:
  /// **'SUBJECT'**
  String get teacherReportsSubjectLabel;

  /// No description provided for @teacherReportsStudentLabel.
  ///
  /// In en, this message translates to:
  /// **'STUDENT'**
  String get teacherReportsStudentLabel;

  /// No description provided for @teacherReportsChooseStudent.
  ///
  /// In en, this message translates to:
  /// **'Choose student...'**
  String get teacherReportsChooseStudent;

  /// No description provided for @teacherReportsSelectStudentPrompt.
  ///
  /// In en, this message translates to:
  /// **'Select a student to generate their individual report'**
  String get teacherReportsSelectStudentPrompt;

  /// No description provided for @teacherReportsStandardPhoneLine.
  ///
  /// In en, this message translates to:
  /// **'Standard {std}  •  {phone}'**
  String teacherReportsStandardPhoneLine(String std, String phone);

  /// No description provided for @teacherReportsIndividualReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Individual Report — {name}'**
  String teacherReportsIndividualReportTitle(String name);

  /// No description provided for @teacherReportsStandardSubjectPeriod.
  ///
  /// In en, this message translates to:
  /// **'Standard {std} — {subject}  •  {start} to {end}'**
  String teacherReportsStandardSubjectPeriod(
      String std, String subject, String start, String end);

  /// No description provided for @teacherReportsAverageScore.
  ///
  /// In en, this message translates to:
  /// **'Average Score'**
  String get teacherReportsAverageScore;

  /// No description provided for @teacherReportsNoTestResultsForStudent.
  ///
  /// In en, this message translates to:
  /// **'No test results recorded for this student in {subject}.'**
  String teacherReportsNoTestResultsForStudent(String subject);

  /// No description provided for @teacherReportsAttendanceBelow75Student.
  ///
  /// In en, this message translates to:
  /// **'This student\'s attendance is below 75%. Consider scheduling a parent meeting.'**
  String get teacherReportsAttendanceBelow75Student;

  /// No description provided for @teacherReportsColTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get teacherReportsColTest;

  /// No description provided for @teacherReportsColType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get teacherReportsColType;

  /// No description provided for @teacherReportsColMarks.
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get teacherReportsColMarks;

  /// No description provided for @teacherReportsColPercentage.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get teacherReportsColPercentage;

  /// No description provided for @teacherReportsColGrade.
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get teacherReportsColGrade;

  /// No description provided for @teacherReportsColDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get teacherReportsColDate;

  /// No description provided for @adminDashAdminFallback.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get adminDashAdminFallback;

  /// No description provided for @adminDashScopeOverall.
  ///
  /// In en, this message translates to:
  /// **'Overall'**
  String get adminDashScopeOverall;

  /// No description provided for @adminDashScopeClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get adminDashScopeClass;

  /// No description provided for @adminDashScopeTeacher.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get adminDashScopeTeacher;

  /// No description provided for @adminDashAuditChatLogs.
  ///
  /// In en, this message translates to:
  /// **'Audit Chat Logs'**
  String get adminDashAuditChatLogs;

  /// No description provided for @adminDashAuditSmsLogs.
  ///
  /// In en, this message translates to:
  /// **'Audit SMS Logs'**
  String get adminDashAuditSmsLogs;

  /// No description provided for @adminDashClassSchedules.
  ///
  /// In en, this message translates to:
  /// **'Class Schedules'**
  String get adminDashClassSchedules;

  /// No description provided for @adminDashComingSoon.
  ///
  /// In en, this message translates to:
  /// **'{feature} is coming soon.'**
  String adminDashComingSoon(String feature);

  /// No description provided for @adminDashScheduleManagement.
  ///
  /// In en, this message translates to:
  /// **'Schedule management'**
  String get adminDashScheduleManagement;

  /// No description provided for @adminDashAttendanceTrend.
  ///
  /// In en, this message translates to:
  /// **'Attendance Trend'**
  String get adminDashAttendanceTrend;

  /// No description provided for @adminDashAcademicGradeTrend.
  ///
  /// In en, this message translates to:
  /// **'Academic Grade Trend'**
  String get adminDashAcademicGradeTrend;

  /// No description provided for @adminDashScoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get adminDashScoreLabel;

  /// No description provided for @adminDashSubjectPerformance.
  ///
  /// In en, this message translates to:
  /// **'Subject Performance'**
  String get adminDashSubjectPerformance;

  /// No description provided for @adminDashSectionComparison.
  ///
  /// In en, this message translates to:
  /// **'Section Comparison'**
  String get adminDashSectionComparison;

  /// No description provided for @adminDashAttendancePercentLegend.
  ///
  /// In en, this message translates to:
  /// **'Attendance %'**
  String get adminDashAttendancePercentLegend;

  /// No description provided for @adminDashAvgResultPercentLegend.
  ///
  /// In en, this message translates to:
  /// **'Avg Result %'**
  String get adminDashAvgResultPercentLegend;

  /// No description provided for @adminDashFacultySpotlight.
  ///
  /// In en, this message translates to:
  /// **'Faculty Spotlight'**
  String get adminDashFacultySpotlight;

  /// No description provided for @adminDashHighPerformers.
  ///
  /// In en, this message translates to:
  /// **'High Performers'**
  String get adminDashHighPerformers;

  /// No description provided for @adminDashAttendanceAlerts.
  ///
  /// In en, this message translates to:
  /// **'Attendance Alerts'**
  String get adminDashAttendanceAlerts;

  /// No description provided for @adminDashTotalTeachers.
  ///
  /// In en, this message translates to:
  /// **'Total Teachers'**
  String get adminDashTotalTeachers;

  /// No description provided for @adminDashAvgResults.
  ///
  /// In en, this message translates to:
  /// **'Avg. Results'**
  String get adminDashAvgResults;

  /// No description provided for @adminUsersTitle.
  ///
  /// In en, this message translates to:
  /// **'User Management'**
  String get adminUsersTitle;

  /// No description provided for @adminUsersImportTooltip.
  ///
  /// In en, this message translates to:
  /// **'Import via CSV/Excel'**
  String get adminUsersImportTooltip;

  /// No description provided for @adminUsersTabClasses.
  ///
  /// In en, this message translates to:
  /// **'Classes ({count})'**
  String adminUsersTabClasses(int count);

  /// No description provided for @adminUsersTabStudents.
  ///
  /// In en, this message translates to:
  /// **'Students ({count})'**
  String adminUsersTabStudents(int count);

  /// No description provided for @adminUsersTabTeachers.
  ///
  /// In en, this message translates to:
  /// **'Teachers ({count})'**
  String adminUsersTabTeachers(int count);

  /// No description provided for @adminUsersSearchStudentsHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or roll number...'**
  String get adminUsersSearchStudentsHint;

  /// No description provided for @adminUsersSearchTeachersHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or subjects...'**
  String get adminUsersSearchTeachersHint;

  /// No description provided for @adminUsersAddClassTitle.
  ///
  /// In en, this message translates to:
  /// **'Add New Class'**
  String get adminUsersAddClassTitle;

  /// No description provided for @adminUsersGradeHint.
  ///
  /// In en, this message translates to:
  /// **'Std (e.g. 10)'**
  String get adminUsersGradeHint;

  /// No description provided for @adminUsersSectionHint.
  ///
  /// In en, this message translates to:
  /// **'Section (optional, e.g. A)'**
  String get adminUsersSectionHint;

  /// No description provided for @adminUsersAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get adminUsersAdd;

  /// No description provided for @adminUsersClassAdded.
  ///
  /// In en, this message translates to:
  /// **'Class {cls} added.'**
  String adminUsersClassAdded(String cls);

  /// No description provided for @adminUsersAddClassFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to add class.'**
  String get adminUsersAddClassFailed;

  /// No description provided for @adminUsersDeleteClassTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Class'**
  String get adminUsersDeleteClassTitle;

  /// No description provided for @adminUsersDeleteStudentsWarning.
  ///
  /// In en, this message translates to:
  /// **'Permanently deletes {count} student(s) and their login access.'**
  String adminUsersDeleteStudentsWarning(int count);

  /// No description provided for @adminUsersUnassignTeachersWarning.
  ///
  /// In en, this message translates to:
  /// **'Unassigns {count} teacher(s) from this class (their accounts are kept).'**
  String adminUsersUnassignTeachersWarning(int count);

  /// No description provided for @adminUsersDeleteClassPrompt.
  ///
  /// In en, this message translates to:
  /// **'Delete Class {cls}?'**
  String adminUsersDeleteClassPrompt(String cls);

  /// No description provided for @adminUsersCannotBeUndone.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get adminUsersCannotBeUndone;

  /// No description provided for @adminUsersClassDeleted.
  ///
  /// In en, this message translates to:
  /// **'Class {cls} deleted.'**
  String adminUsersClassDeleted(String cls);

  /// No description provided for @adminUsersDeleteClassFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete class.'**
  String get adminUsersDeleteClassFailed;

  /// No description provided for @adminUsersImportComplete.
  ///
  /// In en, this message translates to:
  /// **'Import complete.'**
  String get adminUsersImportComplete;

  /// No description provided for @adminUsersImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to import file. Please check the format and try again.'**
  String get adminUsersImportFailed;

  /// No description provided for @adminUsersConfirmDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Delete'**
  String get adminUsersConfirmDeleteTitle;

  /// No description provided for @adminUsersConfirmDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}? This cannot be undone and removes their login access.'**
  String adminUsersConfirmDeleteBody(String name);

  /// No description provided for @adminUsersThisStudent.
  ///
  /// In en, this message translates to:
  /// **'this student'**
  String get adminUsersThisStudent;

  /// No description provided for @adminUsersThisTeacher.
  ///
  /// In en, this message translates to:
  /// **'this teacher'**
  String get adminUsersThisTeacher;

  /// No description provided for @adminUsersTeacherDeleted.
  ///
  /// In en, this message translates to:
  /// **'Teacher deleted.'**
  String get adminUsersTeacherDeleted;

  /// No description provided for @adminUsersDeleteTeacherFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete teacher.'**
  String get adminUsersDeleteTeacherFailed;

  /// No description provided for @adminUsersUpdateCredentialsFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update credentials.'**
  String get adminUsersUpdateCredentialsFailed;

  /// No description provided for @adminUsersStudentAdded.
  ///
  /// In en, this message translates to:
  /// **'Student added.'**
  String get adminUsersStudentAdded;

  /// No description provided for @adminUsersSomethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get adminUsersSomethingWentWrong;

  /// No description provided for @adminUsersAddTeacherFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to add teacher.'**
  String get adminUsersAddTeacherFailed;

  /// No description provided for @adminUsersUpdateTeacherFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update teacher.'**
  String get adminUsersUpdateTeacherFailed;

  /// No description provided for @adminUsersTeacherAdded.
  ///
  /// In en, this message translates to:
  /// **'Teacher added.'**
  String get adminUsersTeacherAdded;

  /// No description provided for @adminUsersTeacherUpdated.
  ///
  /// In en, this message translates to:
  /// **'Teacher updated.'**
  String get adminUsersTeacherUpdated;

  /// No description provided for @adminUsersNoClassesYet.
  ///
  /// In en, this message translates to:
  /// **'No classes yet. Tap \"Add Class\" to create one.'**
  String get adminUsersNoClassesYet;

  /// No description provided for @adminUsersNoStudentsFound.
  ///
  /// In en, this message translates to:
  /// **'No students found.'**
  String get adminUsersNoStudentsFound;

  /// No description provided for @adminUsersNoTeachersFound.
  ///
  /// In en, this message translates to:
  /// **'No teachers found.'**
  String get adminUsersNoTeachersFound;

  /// No description provided for @adminUsersStudentsCountSuffix.
  ///
  /// In en, this message translates to:
  /// **'{count} Student(s)'**
  String adminUsersStudentsCountSuffix(int count);

  /// No description provided for @adminUsersTeachersCountSuffix.
  ///
  /// In en, this message translates to:
  /// **'{count} Teacher(s)'**
  String adminUsersTeachersCountSuffix(int count);

  /// No description provided for @adminUsersFacultyFallback.
  ///
  /// In en, this message translates to:
  /// **'Faculty'**
  String get adminUsersFacultyFallback;

  /// No description provided for @adminUsersAddClass.
  ///
  /// In en, this message translates to:
  /// **'Add Class'**
  String get adminUsersAddClass;

  /// No description provided for @adminUsersAddTeacher.
  ///
  /// In en, this message translates to:
  /// **'Add Teacher'**
  String get adminUsersAddTeacher;

  /// No description provided for @adminUsersFirstLastRequired.
  ///
  /// In en, this message translates to:
  /// **'First and last name are required.'**
  String get adminUsersFirstLastRequired;

  /// No description provided for @adminUsersEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email address is required.'**
  String get adminUsersEmailRequired;

  /// No description provided for @adminUsersSelectAddClassFirst.
  ///
  /// In en, this message translates to:
  /// **'Please select or add a class first.'**
  String get adminUsersSelectAddClassFirst;

  /// No description provided for @adminUsersEnrolledSubjectsMentors.
  ///
  /// In en, this message translates to:
  /// **'Enrolled Subjects & Mentors'**
  String get adminUsersEnrolledSubjectsMentors;

  /// No description provided for @adminUsersNoMentorAssigned.
  ///
  /// In en, this message translates to:
  /// **'No teacher is assigned to {subject} in this class yet.'**
  String adminUsersNoMentorAssigned(String subject);

  /// No description provided for @adminUsersAssignTeacherHint.
  ///
  /// In en, this message translates to:
  /// **'Assign teacher'**
  String get adminUsersAssignTeacherHint;

  /// No description provided for @adminUsersNewPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'New password (leave blank to keep current)'**
  String get adminUsersNewPasswordHint;

  /// No description provided for @adminUsersEditTeacher.
  ///
  /// In en, this message translates to:
  /// **'Edit Teacher'**
  String get adminUsersEditTeacher;

  /// No description provided for @adminUsersPasswordRequiredNewTeacher.
  ///
  /// In en, this message translates to:
  /// **'Password is required for new teachers.'**
  String get adminUsersPasswordRequiredNewTeacher;

  /// No description provided for @adminUsersAssignClassRequired.
  ///
  /// In en, this message translates to:
  /// **'Assign at least one lecturing class to this teacher.'**
  String get adminUsersAssignClassRequired;

  /// No description provided for @adminUsersDepartmentSubjects.
  ///
  /// In en, this message translates to:
  /// **'Subjects (optional)'**
  String get adminUsersDepartmentSubjects;

  /// No description provided for @adminUsersNoSubjectsHint.
  ///
  /// In en, this message translates to:
  /// **'No subjects yet — add one via a class-subject pairing below once teachers exist.'**
  String get adminUsersNoSubjectsHint;

  /// No description provided for @adminUsersLecturingClasses.
  ///
  /// In en, this message translates to:
  /// **'Lecturing Classes / Std (optional)'**
  String get adminUsersLecturingClasses;

  /// No description provided for @adminUsersNoClassesHint.
  ///
  /// In en, this message translates to:
  /// **'No classes created yet — add one in the Classes tab first.'**
  String get adminUsersNoClassesHint;

  /// No description provided for @adminUsersQualificationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Qualifications (comma separated, optional)'**
  String get adminUsersQualificationsLabel;

  /// No description provided for @adminUsersSubjectsTaughtPerClass.
  ///
  /// In en, this message translates to:
  /// **'Subjects Taught Per Class'**
  String get adminUsersSubjectsTaughtPerClass;

  /// No description provided for @adminUsersPickSubjectsFirst.
  ///
  /// In en, this message translates to:
  /// **'Pick subjects above first.'**
  String get adminUsersPickSubjectsFirst;

  /// No description provided for @adminUsersDepartmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Department'**
  String get adminUsersDepartmentLabel;

  /// No description provided for @adminUsersPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get adminUsersPasswordLabel;

  /// No description provided for @adminLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave Approvals'**
  String get adminLeaveTitle;

  /// No description provided for @adminLeaveFilterApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get adminLeaveFilterApproved;

  /// No description provided for @adminLeaveFilterRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get adminLeaveFilterRejected;

  /// No description provided for @adminLeaveNoRequestsFound.
  ///
  /// In en, this message translates to:
  /// **'No {filter} leave requests found.'**
  String adminLeaveNoRequestsFound(String filter);

  /// No description provided for @adminAnnouncementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get adminAnnouncementsTitle;

  /// No description provided for @adminAnnouncementsTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title and message are required.'**
  String get adminAnnouncementsTitleRequired;

  /// No description provided for @adminAnnouncementsSent.
  ///
  /// In en, this message translates to:
  /// **'Announcement sent.'**
  String get adminAnnouncementsSent;

  /// No description provided for @adminAnnouncementsSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to send announcement.'**
  String get adminAnnouncementsSendFailed;

  /// No description provided for @adminAnnouncementsNewHeader.
  ///
  /// In en, this message translates to:
  /// **'New Announcement'**
  String get adminAnnouncementsNewHeader;

  /// No description provided for @adminAnnouncementsTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get adminAnnouncementsTitleLabel;

  /// No description provided for @adminAnnouncementsMessageLabel.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get adminAnnouncementsMessageLabel;

  /// No description provided for @adminAnnouncementsSendToHint.
  ///
  /// In en, this message translates to:
  /// **'Send to (leave empty for everyone)'**
  String get adminAnnouncementsSendToHint;

  /// No description provided for @adminAnnouncementsTeachers.
  ///
  /// In en, this message translates to:
  /// **'Teachers'**
  String get adminAnnouncementsTeachers;

  /// No description provided for @adminAnnouncementsStudents.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get adminAnnouncementsStudents;

  /// No description provided for @adminAnnouncementsLimitGradesHint.
  ///
  /// In en, this message translates to:
  /// **'Limit to grades (optional)'**
  String get adminAnnouncementsLimitGradesHint;

  /// No description provided for @adminAnnouncementsNoClassesYet.
  ///
  /// In en, this message translates to:
  /// **'No classes created yet.'**
  String get adminAnnouncementsNoClassesYet;

  /// No description provided for @adminAnnouncementsGradeChip.
  ///
  /// In en, this message translates to:
  /// **'Grade {g}'**
  String adminAnnouncementsGradeChip(String g);

  /// No description provided for @adminAnnouncementsSending.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get adminAnnouncementsSending;

  /// No description provided for @adminAnnouncementsSendButton.
  ///
  /// In en, this message translates to:
  /// **'Send Announcement'**
  String get adminAnnouncementsSendButton;

  /// No description provided for @adminAnnouncementsSentHeader.
  ///
  /// In en, this message translates to:
  /// **'Sent Announcements'**
  String get adminAnnouncementsSentHeader;

  /// No description provided for @adminAnnouncementsNoneSentYet.
  ///
  /// In en, this message translates to:
  /// **'No announcements sent yet.'**
  String get adminAnnouncementsNoneSentYet;

  /// No description provided for @adminAnnouncementsEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get adminAnnouncementsEveryone;

  /// No description provided for @adminAnnouncementsGradesScope.
  ///
  /// In en, this message translates to:
  /// **'Grades {list}'**
  String adminAnnouncementsGradesScope(String list);

  /// No description provided for @adminChatLogsTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat Log Audit'**
  String get adminChatLogsTitle;

  /// No description provided for @adminChatLogsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by sender, recipient, or content...'**
  String get adminChatLogsSearchHint;

  /// No description provided for @adminChatLogsNoMessagesFound.
  ///
  /// In en, this message translates to:
  /// **'No messages found.'**
  String get adminChatLogsNoMessagesFound;

  /// No description provided for @adminChatLogsDeletedBySender.
  ///
  /// In en, this message translates to:
  /// **'(message deleted by sender)'**
  String get adminChatLogsDeletedBySender;

  /// No description provided for @adminSmsLogsTitle.
  ///
  /// In en, this message translates to:
  /// **'SMS Log Audit'**
  String get adminSmsLogsTitle;

  /// No description provided for @adminSmsLogsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by recipient or content...'**
  String get adminSmsLogsSearchHint;

  /// No description provided for @adminSmsLogsNoRecordsFound.
  ///
  /// In en, this message translates to:
  /// **'No SMS records found.'**
  String get adminSmsLogsNoRecordsFound;

  /// No description provided for @adminSmsLogsUnknownRecipient.
  ///
  /// In en, this message translates to:
  /// **'Unknown recipient'**
  String get adminSmsLogsUnknownRecipient;

  /// No description provided for @adminSmsLogsSentBy.
  ///
  /// In en, this message translates to:
  /// **'Sent by {sender} • {time}'**
  String adminSmsLogsSentBy(String sender, String time);

  /// No description provided for @adminSmsLogsSystemFallback.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get adminSmsLogsSystemFallback;

  /// No description provided for @adminSmsLogsStatusSent.
  ///
  /// In en, this message translates to:
  /// **'SENT'**
  String get adminSmsLogsStatusSent;

  /// No description provided for @adminSmsLogsStatusDelivered.
  ///
  /// In en, this message translates to:
  /// **'DELIVERED'**
  String get adminSmsLogsStatusDelivered;

  /// No description provided for @adminSmsLogsStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'FAILED'**
  String get adminSmsLogsStatusFailed;

  /// No description provided for @adminSmsLogsStatusPending.
  ///
  /// In en, this message translates to:
  /// **'PENDING'**
  String get adminSmsLogsStatusPending;

  /// No description provided for @adminReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get adminReportsTitle;

  /// No description provided for @adminReportsNoClassesYet.
  ///
  /// In en, this message translates to:
  /// **'No classes yet.'**
  String get adminReportsNoClassesYet;

  /// No description provided for @adminReportsTestScoreRecords.
  ///
  /// In en, this message translates to:
  /// **'Test Score Records'**
  String get adminReportsTestScoreRecords;

  /// No description provided for @adminReportsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by student, test, or subject...'**
  String get adminReportsSearchHint;

  /// No description provided for @adminReportsNoTestScoresFound.
  ///
  /// In en, this message translates to:
  /// **'No test scores found.'**
  String get adminReportsNoTestScoresFound;

  /// No description provided for @adminReportsShowingOf.
  ///
  /// In en, this message translates to:
  /// **'Showing 50 of {count} records. Refine your search to see more.'**
  String adminReportsShowingOf(int count);

  /// No description provided for @superAdminDashRevenueOverview.
  ///
  /// In en, this message translates to:
  /// **'REVENUE OVERVIEW'**
  String get superAdminDashRevenueOverview;

  /// No description provided for @superAdminDashRevenueCollectedTitle.
  ///
  /// In en, this message translates to:
  /// **'{amount} collected across the platform'**
  String superAdminDashRevenueCollectedTitle(String amount);

  /// No description provided for @superAdminDashViewPaymentsHistory.
  ///
  /// In en, this message translates to:
  /// **'View Payments History'**
  String get superAdminDashViewPaymentsHistory;

  /// No description provided for @superAdminDashTotalAdmins.
  ///
  /// In en, this message translates to:
  /// **'Total Admins'**
  String get superAdminDashTotalAdmins;

  /// No description provided for @superAdminDashRevenueCollectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Revenue Collected'**
  String get superAdminDashRevenueCollectedLabel;

  /// No description provided for @superAdminDashQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get superAdminDashQuickActions;

  /// No description provided for @superAdminDashManageAdmins.
  ///
  /// In en, this message translates to:
  /// **'Manage Administrators'**
  String get superAdminDashManageAdmins;

  /// No description provided for @superAdminDashManageAdminsDesc.
  ///
  /// In en, this message translates to:
  /// **'Create, search, or edit system admin accounts'**
  String get superAdminDashManageAdminsDesc;

  /// No description provided for @superAdminDashViewPaymentsLedger.
  ///
  /// In en, this message translates to:
  /// **'View Payments Ledger'**
  String get superAdminDashViewPaymentsLedger;

  /// No description provided for @superAdminDashViewPaymentsLedgerDesc.
  ///
  /// In en, this message translates to:
  /// **'Track tuition fees and invoice states'**
  String get superAdminDashViewPaymentsLedgerDesc;

  /// No description provided for @superAdminDashRecentPayments.
  ///
  /// In en, this message translates to:
  /// **'Recent Payments'**
  String get superAdminDashRecentPayments;

  /// No description provided for @superAdminDashNoPaymentRecords.
  ///
  /// In en, this message translates to:
  /// **'No payment records yet.'**
  String get superAdminDashNoPaymentRecords;

  /// No description provided for @superAdminDashUnknownStudent.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get superAdminDashUnknownStudent;

  /// No description provided for @superAdminDashStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'PAID'**
  String get superAdminDashStatusPaid;

  /// No description provided for @superAdminDashStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'FAILED'**
  String get superAdminDashStatusFailed;

  /// No description provided for @superAdminDashStatusPending.
  ///
  /// In en, this message translates to:
  /// **'PENDING'**
  String get superAdminDashStatusPending;

  /// No description provided for @superAdminAdminsTitle.
  ///
  /// In en, this message translates to:
  /// **'Administrators'**
  String get superAdminAdminsTitle;

  /// No description provided for @superAdminAdminsNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No administrators found.'**
  String get superAdminAdminsNoneFound;

  /// No description provided for @superAdminAdminsActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get superAdminAdminsActive;

  /// No description provided for @superAdminAdminsPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get superAdminAdminsPaused;

  /// No description provided for @superAdminPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payments History'**
  String get superAdminPaymentsTitle;

  /// No description provided for @superAdminPaymentsNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No payment records found.'**
  String get superAdminPaymentsNoneFound;

  /// No description provided for @chatListStartNewChat.
  ///
  /// In en, this message translates to:
  /// **'Start a New Chat'**
  String get chatListStartNewChat;

  /// No description provided for @chatListSearchContacts.
  ///
  /// In en, this message translates to:
  /// **'Search contacts...'**
  String get chatListSearchContacts;

  /// No description provided for @chatListNoMatchingContacts.
  ///
  /// In en, this message translates to:
  /// **'No matching contacts found.'**
  String get chatListNoMatchingContacts;

  /// No description provided for @chatListMessagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get chatListMessagesTitle;

  /// No description provided for @chatListNoActiveConversations.
  ///
  /// In en, this message translates to:
  /// **'No active conversations found.'**
  String get chatListNoActiveConversations;

  /// No description provided for @chatListTapNewChatHint.
  ///
  /// In en, this message translates to:
  /// **'Tap \"New Chat\" to connect with others.'**
  String get chatListTapNewChatHint;

  /// No description provided for @chatListNewChat.
  ///
  /// In en, this message translates to:
  /// **'New Chat'**
  String get chatListNewChat;

  /// No description provided for @chatMessageDeletedByDefault.
  ///
  /// In en, this message translates to:
  /// **'This message was deleted'**
  String get chatMessageDeletedByDefault;

  /// No description provided for @chatNoAppToOpen.
  ///
  /// In en, this message translates to:
  /// **'No app found to open this file.'**
  String get chatNoAppToOpen;

  /// No description provided for @chatFailedOpenAttachment.
  ///
  /// In en, this message translates to:
  /// **'Failed to open attachment.'**
  String get chatFailedOpenAttachment;

  /// No description provided for @chatDeleteMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Message'**
  String get chatDeleteMessageTitle;

  /// No description provided for @chatDeleteMessageConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this message? This cannot be undone.'**
  String get chatDeleteMessageConfirm;

  /// No description provided for @chatNotConnectedReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Not connected — reconnecting...'**
  String get chatNotConnectedReconnecting;

  /// No description provided for @chatFailedDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete message.'**
  String get chatFailedDeleteMessage;

  /// No description provided for @chatFailedSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to send message.'**
  String get chatFailedSendMessage;

  /// No description provided for @chatVideoTapToPlay.
  ///
  /// In en, this message translates to:
  /// **'Video · Tap to play'**
  String get chatVideoTapToPlay;

  /// No description provided for @chatDocumentTapToOpen.
  ///
  /// In en, this message translates to:
  /// **'Document · Tap to open'**
  String get chatDocumentTapToOpen;

  /// No description provided for @chatAudioTapToPlay.
  ///
  /// In en, this message translates to:
  /// **'Audio · Tap to play'**
  String get chatAudioTapToPlay;

  /// No description provided for @chatSayHello.
  ///
  /// In en, this message translates to:
  /// **'Say hello to {name}!'**
  String chatSayHello(String name);

  /// No description provided for @chatTypeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get chatTypeMessage;

  /// No description provided for @chatAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get chatAudio;

  /// No description provided for @underDevelopmentMessage.
  ///
  /// In en, this message translates to:
  /// **'This section is under development. Detailed performance reports will be available here soon.'**
  String get underDevelopmentMessage;

  /// No description provided for @pointsCardPtsValue.
  ///
  /// In en, this message translates to:
  /// **'{count} pts'**
  String pointsCardPtsValue(int count);

  /// No description provided for @pointsCardAttendanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Attendance Points • {streak}/15d streak'**
  String pointsCardAttendanceLabel(int streak);

  /// No description provided for @pointsCardTestLabel.
  ///
  /// In en, this message translates to:
  /// **'Test Points • {count} tests'**
  String pointsCardTestLabel(int count);

  /// No description provided for @pointsCardBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Points Breakdown'**
  String get pointsCardBreakdownTitle;

  /// No description provided for @pointsCardTotalPts.
  ///
  /// In en, this message translates to:
  /// **'{count} total pts'**
  String pointsCardTotalPts(int count);

  /// No description provided for @pointsCardAttendancePointsSection.
  ///
  /// In en, this message translates to:
  /// **'Attendance Points'**
  String get pointsCardAttendancePointsSection;

  /// No description provided for @pointsCardDaysAttended.
  ///
  /// In en, this message translates to:
  /// **'Days attended'**
  String get pointsCardDaysAttended;

  /// No description provided for @pointsCardDailyPoints.
  ///
  /// In en, this message translates to:
  /// **'Daily points (5/day)'**
  String get pointsCardDailyPoints;

  /// No description provided for @pointsCard15DayStreakBonuses.
  ///
  /// In en, this message translates to:
  /// **'15-day streak bonuses'**
  String get pointsCard15DayStreakBonuses;

  /// No description provided for @pointsCardBonusPoints.
  ///
  /// In en, this message translates to:
  /// **'Bonus points (25/streak)'**
  String get pointsCardBonusPoints;

  /// No description provided for @pointsCardCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get pointsCardCurrentStreak;

  /// No description provided for @pointsCardStreakOf15.
  ///
  /// In en, this message translates to:
  /// **'{count} / 15 days'**
  String pointsCardStreakOf15(int count);

  /// No description provided for @pointsCardTestPointsSection.
  ///
  /// In en, this message translates to:
  /// **'Test Points'**
  String get pointsCardTestPointsSection;

  /// No description provided for @pointsCardNoTestsYet.
  ///
  /// In en, this message translates to:
  /// **'No tests recorded yet.'**
  String get pointsCardNoTestsYet;

  /// No description provided for @pointsCardTestRowLabel.
  ///
  /// In en, this message translates to:
  /// **'{title} ({subject})'**
  String pointsCardTestRowLabel(String title, String subject);

  /// No description provided for @pointsCardTestRowValue.
  ///
  /// In en, this message translates to:
  /// **'{pct}% → {pts} pts'**
  String pointsCardTestRowValue(String pct, String pts);

  /// No description provided for @accountSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to switch account profile.'**
  String get accountSwitchFailed;

  /// No description provided for @accountSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch Profile'**
  String get accountSwitchTitle;

  /// No description provided for @accountSwitchNoOtherProfiles.
  ///
  /// In en, this message translates to:
  /// **'No other profiles found. You can add an existing account to switch between profiles.'**
  String get accountSwitchNoOtherProfiles;

  /// No description provided for @accountSwitchAddExisting.
  ///
  /// In en, this message translates to:
  /// **'Add Existing Account'**
  String get accountSwitchAddExisting;

  /// No description provided for @reportWidgetsDefaultAttentionMessage.
  ///
  /// In en, this message translates to:
  /// **'Attendance rate is below 75%. Please contact the class teacher to review attendance concerns.'**
  String get reportWidgetsDefaultAttentionMessage;

  /// No description provided for @reportWidgetsAttentionRequired.
  ///
  /// In en, this message translates to:
  /// **'Attention Required'**
  String get reportWidgetsAttentionRequired;

  /// No description provided for @reportWidgetsTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get reportWidgetsTotalLabel;

  /// No description provided for @reportWidgetsAttendancePatternTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance Pattern'**
  String get reportWidgetsAttendancePatternTitle;

  /// No description provided for @reportWidgetsPeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get reportWidgetsPeriodLabel;

  /// No description provided for @reportWidgetsAllSubjects.
  ///
  /// In en, this message translates to:
  /// **'All Subjects'**
  String get reportWidgetsAllSubjects;

  /// No description provided for @reportWidgetsHighestScore.
  ///
  /// In en, this message translates to:
  /// **'Highest Score'**
  String get reportWidgetsHighestScore;

  /// No description provided for @reportWidgetsPassRate.
  ///
  /// In en, this message translates to:
  /// **'Pass Rate'**
  String get reportWidgetsPassRate;

  /// No description provided for @reportWidgetsNoTestResultsPeriod.
  ///
  /// In en, this message translates to:
  /// **'No test results recorded for this period{subjectSuffix}.'**
  String reportWidgetsNoTestResultsPeriod(String subjectSuffix);

  /// No description provided for @reportWidgetsInSubjectSuffix.
  ///
  /// In en, this message translates to:
  /// **' in {subject}'**
  String reportWidgetsInSubjectSuffix(String subject);

  /// No description provided for @authNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account?'**
  String get authNoAccount;

  /// No description provided for @authSignUpLink.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get authSignUpLink;

  /// No description provided for @applyTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply for access'**
  String get applyTitle;

  /// No description provided for @applySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Register your school or institute. We will review and approve it.'**
  String get applySubtitle;

  /// No description provided for @applyOrgName.
  ///
  /// In en, this message translates to:
  /// **'Organization name'**
  String get applyOrgName;

  /// No description provided for @applyOwnerName.
  ///
  /// In en, this message translates to:
  /// **'Owner / applicant name'**
  String get applyOwnerName;

  /// No description provided for @applyPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get applyPhone;

  /// No description provided for @applyEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get applyEmail;

  /// No description provided for @applyWebsiteOptional.
  ///
  /// In en, this message translates to:
  /// **'Website (optional)'**
  String get applyWebsiteOptional;

  /// No description provided for @applyAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get applyAddress;

  /// No description provided for @applyCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get applyCity;

  /// No description provided for @applyState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get applyState;

  /// No description provided for @applyPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get applyPassword;

  /// No description provided for @applyConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get applyConfirmPassword;

  /// No description provided for @applyRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get applyRequired;

  /// No description provided for @applyEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get applyEmailInvalid;

  /// No description provided for @applyPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get applyPasswordShort;

  /// No description provided for @applyPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get applyPasswordMismatch;

  /// No description provided for @applyAgree.
  ///
  /// In en, this message translates to:
  /// **'I confirm the details are correct and agree to the {policy}.'**
  String applyAgree(String policy);

  /// No description provided for @applyAgreeRequired.
  ///
  /// In en, this message translates to:
  /// **'Please accept to continue'**
  String get applyAgreeRequired;

  /// No description provided for @applySubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit application'**
  String get applySubmit;

  /// No description provided for @applyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not submit your application. Please try again.'**
  String get applyFailed;

  /// No description provided for @applySuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Application submitted'**
  String get applySuccessTitle;

  /// No description provided for @applySuccessBody.
  ///
  /// In en, this message translates to:
  /// **'Your application was successful. Our team will review it and get back to you at {email} once it is approved.'**
  String applySuccessBody(String email);

  /// No description provided for @applyReference.
  ///
  /// In en, this message translates to:
  /// **'Reference: {ref}'**
  String applyReference(String ref);

  /// No description provided for @applySuccessHint.
  ///
  /// In en, this message translates to:
  /// **'After approval, sign in with the email and password you just set. Until then, signing in shows your application status.'**
  String get applySuccessHint;

  /// No description provided for @applyBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get applyBackToSignIn;

  /// No description provided for @applyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get applyHaveAccount;

  /// No description provided for @navApplications.
  ///
  /// In en, this message translates to:
  /// **'Applications'**
  String get navApplications;

  /// No description provided for @applicationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Applications'**
  String get applicationsTitle;

  /// No description provided for @applicationsPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get applicationsPending;

  /// No description provided for @applicationsApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get applicationsApproved;

  /// No description provided for @applicationsDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get applicationsDeclined;

  /// No description provided for @applicationsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name, owner, email, city'**
  String get applicationsSearchHint;

  /// No description provided for @applicationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No applications here.'**
  String get applicationsEmpty;

  /// No description provided for @applicationsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load applications.'**
  String get applicationsLoadFailed;

  /// No description provided for @applicationsActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get applicationsActionFailed;

  /// No description provided for @applicationsApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get applicationsApprove;

  /// No description provided for @applicationsApproveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Approve anyway'**
  String get applicationsApproveAnyway;

  /// No description provided for @applicationsDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get applicationsDecline;

  /// No description provided for @applicationsConfirmDecline.
  ///
  /// In en, this message translates to:
  /// **'Confirm decline'**
  String get applicationsConfirmDecline;

  /// No description provided for @applicationsDeclineReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for declining (the applicant will see this)'**
  String get applicationsDeclineReason;

  /// No description provided for @applicationsReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please give a reason.'**
  String get applicationsReasonRequired;

  /// No description provided for @applicationsApproveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Approve \"{name}\"? They will be able to sign in right away.'**
  String applicationsApproveConfirm(String name);

  /// No description provided for @applicationsApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied {date}'**
  String applicationsApplied(String date);

  /// No description provided for @applicationsOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get applicationsOwner;

  /// No description provided for @applicationsWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get applicationsWebsite;

  /// No description provided for @applicationsCityState.
  ///
  /// In en, this message translates to:
  /// **'City / State'**
  String get applicationsCityState;

  /// No description provided for @applicationsReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get applicationsReference;

  /// No description provided for @applicationsDeclineReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Decline reason'**
  String get applicationsDeclineReasonLabel;

  /// No description provided for @settingsMenuDeleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get settingsMenuDeleteAccountTitle;

  /// No description provided for @settingsMenuDeleteAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete your account and data'**
  String get settingsMenuDeleteAccountSubtitle;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account and your personal records (attendance, results, messages and notifications). Content you created for the school, such as homework and announcements, stays with the school. This cannot be undone.'**
  String get deleteAccountBody;

  /// No description provided for @deleteOrgBody.
  ///
  /// In en, this message translates to:
  /// **'You are the only admin of {org}. Deleting your account will permanently delete the whole organization: every teacher and student account, attendance, results, homework, announcements, chats and uploaded files. This cannot be undone.'**
  String deleteOrgBody(String org);

  /// No description provided for @deleteOrgTypeName.
  ///
  /// In en, this message translates to:
  /// **'Type the organization name to confirm'**
  String get deleteOrgTypeName;

  /// No description provided for @deleteAccountPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get deleteAccountPassword;

  /// No description provided for @deleteAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccountButton;

  /// No description provided for @deleteOrgButton.
  ///
  /// In en, this message translates to:
  /// **'Delete organization'**
  String get deleteOrgButton;

  /// No description provided for @deleteAccountPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password to confirm.'**
  String get deleteAccountPasswordRequired;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the account. Please try again.'**
  String get deleteAccountFailed;

  /// No description provided for @applicationsAppliedOn.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get applicationsAppliedOn;

  /// No description provided for @applyPrivacyPolicyLink.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get applyPrivacyPolicyLink;

  /// No description provided for @privacyPolicyClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get privacyPolicyClose;

  /// No description provided for @privacyPolicyOpenFull.
  ///
  /// In en, this message translates to:
  /// **'Open full page'**
  String get privacyPolicyOpenFull;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @adminImportButton.
  ///
  /// In en, this message translates to:
  /// **'Bulk import'**
  String get adminImportButton;

  /// No description provided for @adminImportTemplate.
  ///
  /// In en, this message translates to:
  /// **'Download template'**
  String get adminImportTemplate;

  /// No description provided for @adminImportTemplateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not download the template.'**
  String get adminImportTemplateFailed;

  /// No description provided for @adminImportProgress.
  ///
  /// In en, this message translates to:
  /// **'Importing… {done} of {total}'**
  String adminImportProgress(int done, int total);

  /// No description provided for @adminImportFinished.
  ///
  /// In en, this message translates to:
  /// **'Import finished'**
  String get adminImportFinished;

  /// No description provided for @adminImportSummary.
  ///
  /// In en, this message translates to:
  /// **'{imported} imported, {failed} skipped'**
  String adminImportSummary(int imported, int failed);

  /// No description provided for @adminImportRowError.
  ///
  /// In en, this message translates to:
  /// **'Row {row} ({name}): {message}'**
  String adminImportRowError(int row, String name, String message);

  /// No description provided for @adminImportNoErrors.
  ///
  /// In en, this message translates to:
  /// **'All rows were imported.'**
  String get adminImportNoErrors;

  /// No description provided for @adminImportHint.
  ///
  /// In en, this message translates to:
  /// **'Use the template so the columns match.'**
  String get adminImportHint;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statsTitle;

  /// No description provided for @statsScopeOverall.
  ///
  /// In en, this message translates to:
  /// **'Overall'**
  String get statsScopeOverall;

  /// No description provided for @statsScopeClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get statsScopeClass;

  /// No description provided for @statsScopeSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get statsScopeSubject;

  /// No description provided for @statsClassLabel.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get statsClassLabel;

  /// No description provided for @statsSubjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get statsSubjectLabel;

  /// No description provided for @statsAllClasses.
  ///
  /// In en, this message translates to:
  /// **'All classes'**
  String get statsAllClasses;

  /// No description provided for @statsPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get statsPeriodWeek;

  /// No description provided for @statsPeriodLastWeek.
  ///
  /// In en, this message translates to:
  /// **'Last Week'**
  String get statsPeriodLastWeek;

  /// No description provided for @statsPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get statsPeriodMonth;

  /// No description provided for @statsPeriodLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last Month'**
  String get statsPeriodLastMonth;

  /// No description provided for @statsPeriodQuarter.
  ///
  /// In en, this message translates to:
  /// **'Quarter'**
  String get statsPeriodQuarter;

  /// No description provided for @statsPeriodCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get statsPeriodCustom;

  /// No description provided for @statsChartOverTime.
  ///
  /// In en, this message translates to:
  /// **'Attendance & Marks Over Time'**
  String get statsChartOverTime;

  /// No description provided for @statsMarks.
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get statsMarks;

  /// No description provided for @statsFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get statsFrom;

  /// No description provided for @statsTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get statsTo;

  /// No description provided for @statsPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get statsPickDate;

  /// No description provided for @statsRange.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String statsRange(String from, String to);

  /// No description provided for @statsStudents.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get statsStudents;

  /// No description provided for @statsAttendanceRate.
  ///
  /// In en, this message translates to:
  /// **'Attendance rate'**
  String get statsAttendanceRate;

  /// No description provided for @statsPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get statsPresent;

  /// No description provided for @statsAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get statsAbsent;

  /// No description provided for @statsLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get statsLate;

  /// No description provided for @statsRecords.
  ///
  /// In en, this message translates to:
  /// **'Attendance records'**
  String get statsRecords;

  /// No description provided for @statsAvgScore.
  ///
  /// In en, this message translates to:
  /// **'Average score'**
  String get statsAvgScore;

  /// No description provided for @statsPassRate.
  ///
  /// In en, this message translates to:
  /// **'Pass rate'**
  String get statsPassRate;

  /// No description provided for @statsTests.
  ///
  /// In en, this message translates to:
  /// **'Tests held'**
  String get statsTests;

  /// No description provided for @statsResults.
  ///
  /// In en, this message translates to:
  /// **'Results recorded'**
  String get statsResults;

  /// No description provided for @statsHighest.
  ///
  /// In en, this message translates to:
  /// **'Highest score'**
  String get statsHighest;

  /// No description provided for @statsLowest.
  ///
  /// In en, this message translates to:
  /// **'Lowest score'**
  String get statsLowest;

  /// No description provided for @statsPassed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get statsPassed;

  /// No description provided for @statsFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statsFailed;

  /// No description provided for @statsBelowThreshold.
  ///
  /// In en, this message translates to:
  /// **'Students below {threshold}% attendance'**
  String statsBelowThreshold(int threshold);

  /// No description provided for @statsSectionAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get statsSectionAttendance;

  /// No description provided for @statsSectionPerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get statsSectionPerformance;

  /// No description provided for @statsGradeDistribution.
  ///
  /// In en, this message translates to:
  /// **'Grade distribution'**
  String get statsGradeDistribution;

  /// No description provided for @statsByClass.
  ///
  /// In en, this message translates to:
  /// **'By class'**
  String get statsByClass;

  /// No description provided for @statsBySubject.
  ///
  /// In en, this message translates to:
  /// **'By subject'**
  String get statsBySubject;

  /// No description provided for @statsTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get statsTimeline;

  /// No description provided for @statsLowAttendance.
  ///
  /// In en, this message translates to:
  /// **'Low attendance students'**
  String get statsLowAttendance;

  /// No description provided for @statsTopPerformers.
  ///
  /// In en, this message translates to:
  /// **'Top performers'**
  String get statsTopPerformers;

  /// No description provided for @statsNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get statsNeedsAttention;

  /// No description provided for @statsColClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get statsColClass;

  /// No description provided for @statsColSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get statsColSubject;

  /// No description provided for @statsColStudents.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get statsColStudents;

  /// No description provided for @statsColAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attend.'**
  String get statsColAttendance;

  /// No description provided for @statsColAvg.
  ///
  /// In en, this message translates to:
  /// **'Avg'**
  String get statsColAvg;

  /// No description provided for @statsColPass.
  ///
  /// In en, this message translates to:
  /// **'Pass'**
  String get statsColPass;

  /// No description provided for @statsColResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get statsColResults;

  /// No description provided for @statsColPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get statsColPeriod;

  /// No description provided for @statsNoData.
  ///
  /// In en, this message translates to:
  /// **'No data for this selection.'**
  String get statsNoData;

  /// No description provided for @statsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load statistics.'**
  String get statsLoadFailed;

  /// No description provided for @statsAbsentCount.
  ///
  /// In en, this message translates to:
  /// **'{n} absent'**
  String statsAbsentCount(int n);

  /// No description provided for @statsPassMarkNote.
  ///
  /// In en, this message translates to:
  /// **'Pass mark is {mark}%.'**
  String statsPassMarkNote(int mark);

  /// No description provided for @superAdminDashManageOrgs.
  ///
  /// In en, this message translates to:
  /// **'Manage Organisations'**
  String get superAdminDashManageOrgs;

  /// No description provided for @superAdminDashManageOrgsDesc.
  ///
  /// In en, this message translates to:
  /// **'See each organisation with its students, teachers and admins'**
  String get superAdminDashManageOrgsDesc;

  /// No description provided for @orgsTitle.
  ///
  /// In en, this message translates to:
  /// **'Organisations'**
  String get orgsTitle;

  /// No description provided for @orgsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search organisations'**
  String get orgsSearchHint;

  /// No description provided for @orgsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No organisations found.'**
  String get orgsEmpty;

  /// No description provided for @orgsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load organisations.'**
  String get orgsLoadFailed;

  /// No description provided for @orgStudents.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get orgStudents;

  /// No description provided for @orgTeachers.
  ///
  /// In en, this message translates to:
  /// **'Teachers'**
  String get orgTeachers;

  /// No description provided for @orgClasses.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get orgClasses;

  /// No description provided for @orgAdmins.
  ///
  /// In en, this message translates to:
  /// **'Admins'**
  String get orgAdmins;

  /// No description provided for @orgDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Organisation details'**
  String get orgDetailsTitle;

  /// No description provided for @orgAdminsHeading.
  ///
  /// In en, this message translates to:
  /// **'Administrators'**
  String get orgAdminsHeading;

  /// No description provided for @orgPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get orgPlan;

  /// No description provided for @orgCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get orgCreated;

  /// No description provided for @orgInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get orgInactive;

  /// No description provided for @orgNoAdmins.
  ///
  /// In en, this message translates to:
  /// **'No administrators.'**
  String get orgNoAdmins;

  /// No description provided for @settingsMenuComplaintsTitle.
  ///
  /// In en, this message translates to:
  /// **'Teacher Remarks & Complaints'**
  String get settingsMenuComplaintsTitle;

  /// No description provided for @settingsMenuComplaintsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'View behavior, homework & academic remarks'**
  String get settingsMenuComplaintsSubtitle;

  /// No description provided for @studentComplaintsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Remarks or Complaints'**
  String get studentComplaintsEmptyTitle;

  /// No description provided for @studentComplaintsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep up the excellent conduct and consistency in your studies!'**
  String get studentComplaintsEmptySubtitle;

  /// No description provided for @studentComplaintsDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get studentComplaintsDateLabel;

  /// No description provided for @studentComplaintsTeacherLabel.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get studentComplaintsTeacherLabel;

  /// No description provided for @studentComplaintsSubjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get studentComplaintsSubjectLabel;

  /// No description provided for @studentComplaintsCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get studentComplaintsCategoryLabel;

  /// No description provided for @studentComplaintsCustomNote.
  ///
  /// In en, this message translates to:
  /// **'Teacher\'s Note'**
  String get studentComplaintsCustomNote;

  /// No description provided for @studentComplaintsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get studentComplaintsClear;

  /// No description provided for @studentComplaintsSave.
  ///
  /// In en, this message translates to:
  /// **'Save Complaints'**
  String get studentComplaintsSave;

  /// No description provided for @settingsEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get settingsEmailLabel;

  /// No description provided for @settingsEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get settingsEmailInvalid;

  /// No description provided for @settingsPhoneOptionalHint.
  ///
  /// In en, this message translates to:
  /// **'Phone Number (optional)'**
  String get settingsPhoneOptionalHint;

  /// No description provided for @settingsPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid phone number.'**
  String get settingsPhoneInvalid;

  /// No description provided for @settingsPasswordSecurityHeader.
  ///
  /// In en, this message translates to:
  /// **'Password & Security'**
  String get settingsPasswordSecurityHeader;

  /// No description provided for @settingsCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get settingsCurrentPassword;

  /// No description provided for @settingsCurrentPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Current password is required to change email, phone, or password.'**
  String get settingsCurrentPasswordRequired;

  /// No description provided for @settingsNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password (optional)'**
  String get settingsNewPassword;

  /// No description provided for @settingsConfirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get settingsConfirmNewPassword;

  /// No description provided for @settingsPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters.'**
  String get settingsPasswordTooShort;

  /// No description provided for @settingsPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'New passwords do not match.'**
  String get settingsPasswordsDoNotMatch;

  /// No description provided for @settingsShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get settingsShowPassword;

  /// No description provided for @settingsHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get settingsHidePassword;

  /// No description provided for @notificationJustNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get notificationJustNow;

  /// No description provided for @notificationMessageHeader.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get notificationMessageHeader;

  /// No description provided for @notificationNoAdditionalText.
  ///
  /// In en, this message translates to:
  /// **'No additional message text.'**
  String get notificationNoAdditionalText;

  /// No description provided for @notificationBackToNotifications.
  ///
  /// In en, this message translates to:
  /// **'Back to Notifications'**
  String get notificationBackToNotifications;

  /// No description provided for @notificationTypeAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get notificationTypeAttendance;

  /// No description provided for @notificationTypeHomework.
  ///
  /// In en, this message translates to:
  /// **'Homework'**
  String get notificationTypeHomework;

  /// No description provided for @notificationTypeLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave Update'**
  String get notificationTypeLeave;

  /// No description provided for @notificationTypeResult.
  ///
  /// In en, this message translates to:
  /// **'Exam Result'**
  String get notificationTypeResult;

  /// No description provided for @notificationTypeTest.
  ///
  /// In en, this message translates to:
  /// **'Class Test'**
  String get notificationTypeTest;

  /// No description provided for @notificationTypeChat.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get notificationTypeChat;

  /// No description provided for @notificationTypeSchedule.
  ///
  /// In en, this message translates to:
  /// **'Timetable'**
  String get notificationTypeSchedule;

  /// No description provided for @notificationTypeAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get notificationTypeAnnouncement;

  /// No description provided for @notificationTypeStudyMaterial.
  ///
  /// In en, this message translates to:
  /// **'Study Material'**
  String get notificationTypeStudyMaterial;

  /// No description provided for @notificationTypeGeneral.
  ///
  /// In en, this message translates to:
  /// **'General Alert'**
  String get notificationTypeGeneral;

  /// No description provided for @notificationsTriggeringTest.
  ///
  /// In en, this message translates to:
  /// **'Triggering test notification...'**
  String get notificationsTriggeringTest;

  /// No description provided for @notificationsSendTestTooltip.
  ///
  /// In en, this message translates to:
  /// **'Send Test Notification'**
  String get notificationsSendTestTooltip;

  /// No description provided for @notificationsOffBanner.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. Tap to enable phone alerts.'**
  String get notificationsOffBanner;

  /// No description provided for @notificationsEnableButton.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get notificationsEnableButton;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good Morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good Afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good Evening'**
  String get greetingEvening;

  /// No description provided for @commonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get commonTryAgain;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonNoDataAvailable.
  ///
  /// In en, this message translates to:
  /// **'No data available'**
  String get commonNoDataAvailable;

  /// No description provided for @commonNoDataYet.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get commonNoDataYet;

  /// No description provided for @commonNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Network error. Please try again.'**
  String get commonNetworkError;

  /// No description provided for @commonUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get commonUnknown;

  /// No description provided for @commonTeacherFallback.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get commonTeacherFallback;

  /// No description provided for @commonGeneralSubject.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get commonGeneralSubject;

  /// No description provided for @commonUserFallback.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get commonUserFallback;

  /// No description provided for @launchPoweredBy.
  ///
  /// In en, this message translates to:
  /// **'Powered by Avyam Edu'**
  String get launchPoweredBy;

  /// No description provided for @studentDashAbsentTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Absent Today'**
  String get studentDashAbsentTodayTitle;

  /// No description provided for @studentDashAbsentTodaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'You have been marked absent today. Tap to view full details.'**
  String get studentDashAbsentTodaySubtitle;

  /// No description provided for @studentDashTapForDetails.
  ///
  /// In en, this message translates to:
  /// **'Tap to view details'**
  String get studentDashTapForDetails;

  /// No description provided for @studentDashSubjectMastery.
  ///
  /// In en, this message translates to:
  /// **'Subject Mastery'**
  String get studentDashSubjectMastery;

  /// No description provided for @studentDashTestDistribution.
  ///
  /// In en, this message translates to:
  /// **'Test Distribution'**
  String get studentDashTestDistribution;

  /// No description provided for @studentDashAttendanceShort.
  ///
  /// In en, this message translates to:
  /// **'Attd.'**
  String get studentDashAttendanceShort;

  /// No description provided for @studentDashTeacherRemarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Teacher Remarks'**
  String get studentDashTeacherRemarksTitle;

  /// No description provided for @studentDashPointsSuffix.
  ///
  /// In en, this message translates to:
  /// **'{points} pts'**
  String studentDashPointsSuffix(int points);

  /// No description provided for @absenceDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Absence Details'**
  String get absenceDetailsTitle;

  /// No description provided for @absenceDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Complete history of your absent records'**
  String get absenceDetailsSubtitle;

  /// No description provided for @absenceDetailsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No absences recorded! Keep up the great attendance.'**
  String get absenceDetailsEmpty;

  /// No description provided for @absenceDetailsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load absence details.'**
  String get absenceDetailsLoadError;

  /// No description provided for @absenceDetailsDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date & Time'**
  String get absenceDetailsDateTime;

  /// No description provided for @absenceDetailsSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get absenceDetailsSubject;

  /// No description provided for @absenceDetailsClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get absenceDetailsClass;

  /// No description provided for @absenceDetailsTeacher.
  ///
  /// In en, this message translates to:
  /// **'Assigned Teacher'**
  String get absenceDetailsTeacher;

  /// No description provided for @absenceDetailsTotalCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Absence(s)'**
  String absenceDetailsTotalCount(int count);

  /// No description provided for @forceUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Required'**
  String get forceUpdateTitle;

  /// No description provided for @forceUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'A newer version of the app is available. Please update to continue using Avyam Edu.'**
  String get forceUpdateBody;

  /// No description provided for @forceUpdateVersion.
  ///
  /// In en, this message translates to:
  /// **'Current version: {version}'**
  String forceUpdateVersion(String version);

  /// No description provided for @forceUpdateButton.
  ///
  /// In en, this message translates to:
  /// **'Update on Play Store'**
  String get forceUpdateButton;

  /// No description provided for @appUpdateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Available'**
  String get appUpdateAvailableTitle;

  /// No description provided for @appUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'A new update of Avyam Edu is available on the Google Play Store.{versionSuffix}'**
  String appUpdateBody(String versionSuffix);

  /// No description provided for @appUpdateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Please update to get the latest features, performance improvements, and bug fixes.'**
  String get appUpdateSubtitle;

  /// No description provided for @appUpdateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get appUpdateLater;

  /// No description provided for @appUpdateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get appUpdateNow;

  /// No description provided for @settingsOrgTitle.
  ///
  /// In en, this message translates to:
  /// **'Organization Settings'**
  String get settingsOrgTitle;

  /// No description provided for @settingsOrgSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add or edit your organization photo/logo and display name'**
  String get settingsOrgSubtitle;

  /// No description provided for @settingsOrgLogoTitle.
  ///
  /// In en, this message translates to:
  /// **'Organization Photo / Logo'**
  String get settingsOrgLogoTitle;

  /// No description provided for @settingsOrgLogoHint.
  ///
  /// In en, this message translates to:
  /// **'PNG, JPG, WEBP or GIF up to 2 MB. Shown across the website and mobile app.'**
  String get settingsOrgLogoHint;

  /// No description provided for @settingsOrgLogoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Logo image must be 2 MB or smaller.'**
  String get settingsOrgLogoTooLarge;

  /// No description provided for @settingsOrgLogoUpdated.
  ///
  /// In en, this message translates to:
  /// **'Organization logo updated successfully!'**
  String get settingsOrgLogoUpdated;

  /// No description provided for @settingsOrgLogoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Organization logo removed.'**
  String get settingsOrgLogoRemoved;

  /// No description provided for @settingsOrgLogoUploadBtn.
  ///
  /// In en, this message translates to:
  /// **'Upload Logo'**
  String get settingsOrgLogoUploadBtn;

  /// No description provided for @settingsOrgLogoChangeBtn.
  ///
  /// In en, this message translates to:
  /// **'Change Logo'**
  String get settingsOrgLogoChangeBtn;

  /// No description provided for @settingsOrgLogoUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get settingsOrgLogoUploading;

  /// No description provided for @settingsOrgLogoRemoveBtn.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsOrgLogoRemoveBtn;

  /// No description provided for @settingsOrgNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Organization Display Name'**
  String get settingsOrgNameTitle;

  /// No description provided for @settingsOrgNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your school or organization name'**
  String get settingsOrgNameHint;

  /// No description provided for @settingsOrgNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Organization name cannot be empty.'**
  String get settingsOrgNameEmpty;

  /// No description provided for @settingsOrgNameUpdated.
  ///
  /// In en, this message translates to:
  /// **'Organization name updated successfully!'**
  String get settingsOrgNameUpdated;

  /// No description provided for @settingsOrgSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get settingsOrgSaveChanges;

  /// No description provided for @settingsComplaintsTotal.
  ///
  /// In en, this message translates to:
  /// **'Total Remarks: {count}'**
  String settingsComplaintsTotal(int count);

  /// No description provided for @settingsComplaintsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review the feedback provided by your teachers below.'**
  String get settingsComplaintsSubtitle;

  /// No description provided for @settingsComplaintsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load remarks'**
  String get settingsComplaintsLoadFailed;

  /// No description provided for @settingsComplaintsConnectError.
  ///
  /// In en, this message translates to:
  /// **'Error connecting to server'**
  String get settingsComplaintsConnectError;

  /// No description provided for @settingsComplaintsDefaultLine.
  ///
  /// In en, this message translates to:
  /// **'Remark recorded by teacher.'**
  String get settingsComplaintsDefaultLine;

  /// No description provided for @accountSwitchLinkedRoles.
  ///
  /// In en, this message translates to:
  /// **'LINKED ROLES (1-TAP SWITCH)'**
  String get accountSwitchLinkedRoles;

  /// No description provided for @accountSwitchSavedAccounts.
  ///
  /// In en, this message translates to:
  /// **'SAVED ACCOUNTS'**
  String get accountSwitchSavedAccounts;

  /// No description provided for @loginChooseRoleTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Account Role'**
  String get loginChooseRoleTitle;

  /// No description provided for @loginSelectStudentTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Student Profile'**
  String get loginSelectStudentTitle;

  /// No description provided for @loginMultiRoleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Multiple roles are linked to these credentials. Select how you want to continue:'**
  String get loginMultiRoleSubtitle;

  /// No description provided for @loginMultiStudentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Multiple students are registered under this mobile number. Select a profile to continue:'**
  String get loginMultiStudentSubtitle;

  /// No description provided for @pieChartTotalTests.
  ///
  /// In en, this message translates to:
  /// **'TESTS'**
  String get pieChartTotalTests;

  /// No description provided for @pieChartTestsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} tests'**
  String pieChartTestsCount(int count);

  /// No description provided for @pieChartSummary.
  ///
  /// In en, this message translates to:
  /// **'Total: {total} tests across {subjects} subjects'**
  String pieChartSummary(int total, int subjects);

  /// No description provided for @areaChartTarget.
  ///
  /// In en, this message translates to:
  /// **'Target ({pct}%)'**
  String areaChartTarget(int pct);

  /// No description provided for @radarNoSubjectData.
  ///
  /// In en, this message translates to:
  /// **'No subject data available'**
  String get radarNoSubjectData;

  /// No description provided for @reportPresetWeek.
  ///
  /// In en, this message translates to:
  /// **'Last Week'**
  String get reportPresetWeek;

  /// No description provided for @reportPresetMonth.
  ///
  /// In en, this message translates to:
  /// **'Last Month'**
  String get reportPresetMonth;

  /// No description provided for @reportPreset3Months.
  ///
  /// In en, this message translates to:
  /// **'Last 3 Months'**
  String get reportPreset3Months;

  /// No description provided for @reportPresetJoining.
  ///
  /// In en, this message translates to:
  /// **'Since Joining'**
  String get reportPresetJoining;

  /// No description provided for @reportPresetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom Range'**
  String get reportPresetCustom;

  /// No description provided for @addOrgTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Organisation'**
  String get addOrgTitle;

  /// No description provided for @addOrgNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Organisation Name *'**
  String get addOrgNameLabel;

  /// No description provided for @addOrgNameMinError.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 2 characters'**
  String get addOrgNameMinError;

  /// No description provided for @addOrgPlanLabel.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get addOrgPlanLabel;

  /// No description provided for @addOrgPlanStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get addOrgPlanStandard;

  /// No description provided for @addOrgPlanFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get addOrgPlanFree;

  /// No description provided for @addOrgPlanEnterprise.
  ///
  /// In en, this message translates to:
  /// **'Enterprise'**
  String get addOrgPlanEnterprise;

  /// No description provided for @addOrgOwnerLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner / Admin Name'**
  String get addOrgOwnerLabel;

  /// No description provided for @addOrgAdminEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Admin Email *'**
  String get addOrgAdminEmailLabel;

  /// No description provided for @addOrgAdminPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Admin Password * (min 8 chars)'**
  String get addOrgAdminPasswordLabel;

  /// No description provided for @addOrgGeneratePassword.
  ///
  /// In en, this message translates to:
  /// **'Generate password'**
  String get addOrgGeneratePassword;

  /// No description provided for @addOrgCreateButton.
  ///
  /// In en, this message translates to:
  /// **'Create Organisation'**
  String get addOrgCreateButton;

  /// No description provided for @editOrgTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Organization'**
  String get editOrgTitle;

  /// No description provided for @editOrgDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get editOrgDiscardTitle;

  /// No description provided for @editOrgDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved edits to this organization. Leaving now will discard them.'**
  String get editOrgDiscardBody;

  /// No description provided for @editOrgKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get editOrgKeepEditing;

  /// No description provided for @editOrgDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get editOrgDiscard;

  /// No description provided for @editOrgReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get editOrgReset;

  /// No description provided for @editOrgProfileSection.
  ///
  /// In en, this message translates to:
  /// **'Organization Profile'**
  String get editOrgProfileSection;

  /// No description provided for @editOrgProfileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Core identity and subscription tier'**
  String get editOrgProfileSubtitle;

  /// No description provided for @editOrgOwnerSection.
  ///
  /// In en, this message translates to:
  /// **'Owner & Contact'**
  String get editOrgOwnerSection;

  /// No description provided for @editOrgOwnerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Primary point of contact and billing details'**
  String get editOrgOwnerSubtitle;

  /// No description provided for @editOrgLocationSection.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get editOrgLocationSection;

  /// No description provided for @editOrgLocationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Campus street address and region'**
  String get editOrgLocationSubtitle;

  /// No description provided for @editOrgAdminSection.
  ///
  /// In en, this message translates to:
  /// **'Admin Access & Security'**
  String get editOrgAdminSection;

  /// No description provided for @editOrgAdminSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reset the organization admin login password'**
  String get editOrgAdminSubtitle;

  /// No description provided for @editOrgGenerateStrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Generate strong password'**
  String get editOrgGenerateStrongPassword;

  /// No description provided for @editOrgCopyPassword.
  ///
  /// In en, this message translates to:
  /// **'Copy password'**
  String get editOrgCopyPassword;

  /// No description provided for @editOrgPasswordCopied.
  ///
  /// In en, this message translates to:
  /// **'Admin password copied to clipboard'**
  String get editOrgPasswordCopied;

  /// No description provided for @editOrgUpdated.
  ///
  /// In en, this message translates to:
  /// **'Organization updated'**
  String get editOrgUpdated;

  /// No description provided for @editOrgAndPasswordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Organization & admin password updated'**
  String get editOrgAndPasswordUpdated;

  /// No description provided for @editOrgNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Organization name is required'**
  String get editOrgNameRequired;

  /// No description provided for @editOrgNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sunrise Public School'**
  String get editOrgNameHint;

  /// No description provided for @editOrgWebsiteLabel.
  ///
  /// In en, this message translates to:
  /// **'Website URL'**
  String get editOrgWebsiteLabel;

  /// No description provided for @editOrgOwnerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner Name'**
  String get editOrgOwnerNameLabel;

  /// No description provided for @editOrgOwnerPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner Phone'**
  String get editOrgOwnerPhoneLabel;

  /// No description provided for @editOrgContactEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact Email'**
  String get editOrgContactEmailLabel;

  /// No description provided for @editOrgContactPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact Phone'**
  String get editOrgContactPhoneLabel;

  /// No description provided for @editOrgStreetAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Street Address'**
  String get editOrgStreetAddressLabel;

  /// No description provided for @editOrgStreetAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Building, street, landmark'**
  String get editOrgStreetAddressHint;

  /// No description provided for @editOrgAdminAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Admin Account'**
  String get editOrgAdminAccountLabel;

  /// No description provided for @editOrgNewAdminPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New Admin Password'**
  String get editOrgNewAdminPasswordLabel;

  /// No description provided for @editOrgPasswordHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to keep the current password unchanged.'**
  String get editOrgPasswordHelper;

  /// No description provided for @editOrgSubscriptionPlan.
  ///
  /// In en, this message translates to:
  /// **'Subscription Plan'**
  String get editOrgSubscriptionPlan;

  /// No description provided for @orgsAddOrg.
  ///
  /// In en, this message translates to:
  /// **'Add Org'**
  String get orgsAddOrg;

  /// No description provided for @orgsPauseTitle.
  ///
  /// In en, this message translates to:
  /// **'Pause organisation'**
  String get orgsPauseTitle;

  /// No description provided for @orgsPauseBody.
  ///
  /// In en, this message translates to:
  /// **'Admins, teachers and students will be blocked until the pause ends.'**
  String get orgsPauseBody;

  /// No description provided for @orgsPauseOneMonth.
  ///
  /// In en, this message translates to:
  /// **'1 month'**
  String get orgsPauseOneMonth;

  /// No description provided for @orgsPausePickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick an end date'**
  String get orgsPausePickDate;

  /// No description provided for @orgsPauseUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {date}'**
  String orgsPauseUntil(String date);

  /// No description provided for @orgsPauseReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get orgsPauseReasonHint;

  /// No description provided for @orgsPauseButton.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get orgsPauseButton;

  /// No description provided for @orgsResumeButton.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get orgsResumeButton;

  /// No description provided for @orgsPausedToast.
  ///
  /// In en, this message translates to:
  /// **'Organisation paused'**
  String get orgsPausedToast;

  /// No description provided for @orgsResumedToast.
  ///
  /// In en, this message translates to:
  /// **'Organisation resumed'**
  String get orgsResumedToast;

  /// No description provided for @orgsDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Organisation deleted'**
  String get orgsDeletedToast;

  /// No description provided for @orgsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete organisation'**
  String get orgsDeleteTitle;

  /// No description provided for @orgsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes the organisation and ALL its data (students, teachers, classes, homework, results, chats…). This cannot be undone.'**
  String get orgsDeleteBody;

  /// No description provided for @orgsDeleteConfirmPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type \"{name}\" to confirm:'**
  String orgsDeleteConfirmPrompt(String name);

  /// No description provided for @statsSelectedDate.
  ///
  /// In en, this message translates to:
  /// **'Selected: {date}'**
  String statsSelectedDate(String date);

  /// No description provided for @statsNoTestsOnDate.
  ///
  /// In en, this message translates to:
  /// **'No tests on this date'**
  String get statsNoTestsOnDate;

  /// No description provided for @statsTestsRecordedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} test result(s) recorded'**
  String statsTestsRecordedCount(int count);

  /// No description provided for @statsAttMarksSummary.
  ///
  /// In en, this message translates to:
  /// **'Att: {att}% • Marks: {marks}%'**
  String statsAttMarksSummary(String att, String marks);

  /// No description provided for @adminUsersImportTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'Target Class for Import'**
  String get adminUsersImportTargetTitle;

  /// No description provided for @adminUsersImportTargetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'All students in the spreadsheet will be added to this class, regardless of what class is written in the file.'**
  String get adminUsersImportTargetSubtitle;

  /// No description provided for @adminUsersExistingClass.
  ///
  /// In en, this message translates to:
  /// **'Existing Class'**
  String get adminUsersExistingClass;

  /// No description provided for @adminUsersCreateNew.
  ///
  /// In en, this message translates to:
  /// **'+ Create New'**
  String get adminUsersCreateNew;

  /// No description provided for @adminUsersSelectClass.
  ///
  /// In en, this message translates to:
  /// **'Select Class'**
  String get adminUsersSelectClass;

  /// No description provided for @adminUsersClassStudentsCount.
  ///
  /// In en, this message translates to:
  /// **'Class {cls} ({count} students)'**
  String adminUsersClassStudentsCount(String cls, int count);

  /// No description provided for @adminUsersChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose File'**
  String get adminUsersChooseFile;

  /// No description provided for @adminUsersAddSubjectTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Subject'**
  String get adminUsersAddSubjectTitle;

  /// No description provided for @adminUsersAddSubjectPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter the name of the subject to assign to this teacher:'**
  String get adminUsersAddSubjectPrompt;

  /// No description provided for @adminUsersSubjectNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject Name'**
  String get adminUsersSubjectNameLabel;

  /// No description provided for @adminUsersAddAndAssign.
  ///
  /// In en, this message translates to:
  /// **'Add & Assign'**
  String get adminUsersAddAndAssign;

  /// No description provided for @adminUsersStdPrefix.
  ///
  /// In en, this message translates to:
  /// **'Std {cls}'**
  String adminUsersStdPrefix(String cls);

  /// No description provided for @fileLimitExceeded.
  ///
  /// In en, this message translates to:
  /// **'File exceeds 2 MB limit. Please select a smaller or compressed document.'**
  String get fileLimitExceeded;

  /// No description provided for @filesLimitExceeded.
  ///
  /// In en, this message translates to:
  /// **'One or more files exceed the 2 MB limit and were skipped.'**
  String get filesLimitExceeded;

  /// No description provided for @chatFilesLimitExceeded.
  ///
  /// In en, this message translates to:
  /// **'One or more files exceed the 2 MB limit and cannot be attached.'**
  String get chatFilesLimitExceeded;

  /// No description provided for @docOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open document'**
  String get docOpenFailed;

  /// No description provided for @cameraOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open camera. Please check permissions.'**
  String get cameraOpenFailed;

  /// No description provided for @teacherTestsUploadQuestionPaper.
  ///
  /// In en, this message translates to:
  /// **'Upload Question Paper'**
  String get teacherTestsUploadQuestionPaper;

  /// No description provided for @teacherTestsUploadAnswerKey.
  ///
  /// In en, this message translates to:
  /// **'Upload Answer Key'**
  String get teacherTestsUploadAnswerKey;

  /// No description provided for @teacherTestsChooseFromStorage.
  ///
  /// In en, this message translates to:
  /// **'Choose PDF, Word doc, or image file from storage'**
  String get teacherTestsChooseFromStorage;

  /// No description provided for @teacherTestsTakeCamera.
  ///
  /// In en, this message translates to:
  /// **'Take from Camera Directly'**
  String get teacherTestsTakeCamera;

  /// No description provided for @teacherTestsCaptureCamera.
  ///
  /// In en, this message translates to:
  /// **'Capture document or page photo using camera'**
  String get teacherTestsCaptureCamera;

  /// No description provided for @teacherAttendanceCustomComplaintHint.
  ///
  /// In en, this message translates to:
  /// **'Write any custom complaint or remark...'**
  String get teacherAttendanceCustomComplaintHint;

  /// No description provided for @downloadShareAction.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get downloadShareAction;

  /// No description provided for @downloadSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {fileName}'**
  String downloadSavedMessage(String fileName);

  /// No description provided for @downloadSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save {fileName}'**
  String downloadSaveFailed(String fileName);

  /// No description provided for @downloadSaveDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Save {fileName}'**
  String downloadSaveDialogTitle(String fileName);

  /// No description provided for @authLoginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed'**
  String get authLoginFailed;

  /// No description provided for @applyRequestFailedStatus.
  ///
  /// In en, this message translates to:
  /// **'Request failed ({statusCode}).'**
  String applyRequestFailedStatus(int statusCode);

  /// No description provided for @applyNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Network error: {error}'**
  String applyNetworkError(String error);

  /// No description provided for @teacherDashSliceHighest.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get teacherDashSliceHighest;

  /// No description provided for @teacherDashSliceAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get teacherDashSliceAverage;

  /// No description provided for @teacherDashSliceLowest.
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get teacherDashSliceLowest;

  /// No description provided for @teacherDashSlicePassRate.
  ///
  /// In en, this message translates to:
  /// **'Pass Rate'**
  String get teacherDashSlicePassRate;

  /// No description provided for @orgsStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get orgsStatusSuspended;

  /// No description provided for @orgsStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get orgsStatusPaused;

  /// No description provided for @orgsPausedUntilLabel.
  ///
  /// In en, this message translates to:
  /// **'Paused until'**
  String get orgsPausedUntilLabel;

  /// No description provided for @orgsPauseReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Pause reason'**
  String get orgsPauseReasonLabel;

  /// No description provided for @commonRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Request failed'**
  String get commonRequestFailed;

  /// No description provided for @adminImportBatchError.
  ///
  /// In en, this message translates to:
  /// **'Batch error'**
  String get adminImportBatchError;

  /// No description provided for @adminUsersStdClassLabel.
  ///
  /// In en, this message translates to:
  /// **'Std / Class'**
  String get adminUsersStdClassLabel;

  /// No description provided for @adminUsersAddSubjectChip.
  ///
  /// In en, this message translates to:
  /// **'+ Add Subject'**
  String get adminUsersAddSubjectChip;

  /// No description provided for @leaveStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get leaveStatusPending;

  /// No description provided for @leaveStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get leaveStatusApproved;

  /// No description provided for @leaveStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get leaveStatusRejected;

  /// No description provided for @leaveTypeFullDay.
  ///
  /// In en, this message translates to:
  /// **'Full Day'**
  String get leaveTypeFullDay;

  /// No description provided for @leaveTypeSingleDay.
  ///
  /// In en, this message translates to:
  /// **'Single Day'**
  String get leaveTypeSingleDay;

  /// No description provided for @leaveTypeMultiDay.
  ///
  /// In en, this message translates to:
  /// **'Multi Day'**
  String get leaveTypeMultiDay;

  /// No description provided for @leaveTypeHalfDay.
  ///
  /// In en, this message translates to:
  /// **'Half Day'**
  String get leaveTypeHalfDay;

  /// No description provided for @leaveTypeMedical.
  ///
  /// In en, this message translates to:
  /// **'Medical'**
  String get leaveTypeMedical;

  /// No description provided for @leaveTypeGeneral.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveTypeGeneral;

  /// No description provided for @reportsDateRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String reportsDateRange(String start, String end);

  /// No description provided for @teacherReportsPercentOfStudents.
  ///
  /// In en, this message translates to:
  /// **'{pct}% of students'**
  String teacherReportsPercentOfStudents(String pct);

  /// No description provided for @reportCopiedClipboard.
  ///
  /// In en, this message translates to:
  /// **'Report copied — paste into a spreadsheet or notes app.'**
  String get reportCopiedClipboard;

  /// No description provided for @teacherStudentsImportFailedStatus.
  ///
  /// In en, this message translates to:
  /// **'Import failed ({statusCode})'**
  String teacherStudentsImportFailedStatus(int statusCode);

  /// No description provided for @teacherStudentsImportedPartialError.
  ///
  /// In en, this message translates to:
  /// **'Imported {success}/{total}. Error: {error}'**
  String teacherStudentsImportedPartialError(
      int success, int total, String error);

  /// No description provided for @adminUsersAssignSubjectsTeachers.
  ///
  /// In en, this message translates to:
  /// **'Assign Subjects & Teachers'**
  String get adminUsersAssignSubjectsTeachers;

  /// No description provided for @adminUsersAssignSubjectsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Selected subjects will be assigned to all {count} student(s) in Class {cls}.'**
  String adminUsersAssignSubjectsSubtitle(String cls, int count);

  /// No description provided for @adminUsersSubjectsCountSuffix.
  ///
  /// In en, this message translates to:
  /// **'{count} Subject(s)'**
  String adminUsersSubjectsCountSuffix(int count);

  /// No description provided for @adminUsersSelectSubjects.
  ///
  /// In en, this message translates to:
  /// **'Select Subjects'**
  String get adminUsersSelectSubjects;

  /// No description provided for @adminUsersAddCustomSubjectHint.
  ///
  /// In en, this message translates to:
  /// **'Add custom subject...'**
  String get adminUsersAddCustomSubjectHint;

  /// No description provided for @adminUsersAssignTeachersToSubjects.
  ///
  /// In en, this message translates to:
  /// **'Assign Teachers to Subjects'**
  String get adminUsersAssignTeachersToSubjects;

  /// No description provided for @adminUsersNoTeacherOptional.
  ///
  /// In en, this message translates to:
  /// **'No teacher assigned (optional)'**
  String get adminUsersNoTeacherOptional;

  /// No description provided for @adminUsersSaveAssignments.
  ///
  /// In en, this message translates to:
  /// **'Save Assignments'**
  String get adminUsersSaveAssignments;

  /// No description provided for @adminUsersAssignmentsSaved.
  ///
  /// In en, this message translates to:
  /// **'Class subjects and teachers updated.'**
  String get adminUsersAssignmentsSaved;

  /// No description provided for @adminUsersAssignmentsFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save class assignments.'**
  String get adminUsersAssignmentsFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'gu'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
