// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonSignOut => 'Sign Out';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSaving => 'Saving...';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonBack => 'Back';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get languageSectionTitle => 'Language';

  @override
  String get languageSectionSubtitle =>
      'Choose the language used across the app';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageGujarati => 'ગુજરાતી';

  @override
  String get languageUpdateFailed =>
      'Failed to update language. Please try again.';

  @override
  String get settingsAccountTitle => 'Account';

  @override
  String get settingsLanguageMenuTitle => 'Language';

  @override
  String get settingsLanguageMenuSubtitle =>
      'Choose English or Gujarati for your account';

  @override
  String get settingsRoleSuperadmin => 'Super Admin';

  @override
  String get settingsRoleAdmin => 'Administrator';

  @override
  String get settingsRoleTeacher => 'Faculty Teacher';

  @override
  String get settingsRoleStudent => 'Student';

  @override
  String get settingsTitleCredentials => 'Account Credentials';

  @override
  String get settingsTitlePreferences => 'User Preferences';

  @override
  String get settingsTitleSupport => 'Help & FAQ';

  @override
  String get settingsTitleAcademicProfile => 'Academic Profile';

  @override
  String get settingsSignOutTitle => 'Sign Out';

  @override
  String get settingsSignOutConfirm => 'Are you sure you want to sign out?';

  @override
  String get settingsMenuMyProfileTitle => 'My Profile';

  @override
  String get settingsMenuMyProfileSubtitle =>
      'View qualifications, experience summary, and student stats';

  @override
  String get settingsMenuCredentialsTitle => 'Account Credentials';

  @override
  String get settingsMenuCredentialsSubtitle =>
      'Edit name, phone number, and account access';

  @override
  String get settingsMenuPreferencesTitle => 'Notification Preferences';

  @override
  String get settingsMenuPreferencesSubtitle =>
      'Toggle push notifications and email summaries';

  @override
  String get settingsMenuManageStudentsTitle => 'Manage Students';

  @override
  String get settingsMenuManageStudentsSubtitle =>
      'Add, edit, or import students in your classes';

  @override
  String get settingsMenuSwitchAccountTitle => 'Switch Account';

  @override
  String get settingsMenuSwitchAccountSubtitle =>
      'Swap active session contexts instantly';

  @override
  String get settingsMenuHelpTitle => 'Help & Support';

  @override
  String get settingsMenuHelpSubtitle =>
      'View support documents and contact administrator';

  @override
  String get settingsMenuPrivacyPolicyTitle => 'Privacy Policy';

  @override
  String get settingsMenuPrivacyPolicySubtitle =>
      'Read our privacy policy and data practices';

  @override
  String get settingsMenuLogoutTitle => 'Logout Account';

  @override
  String get settingsMenuLogoutSubtitle => 'Terminate current active session';

  @override
  String get settingsFirstName => 'First Name';

  @override
  String get settingsLastName => 'Last Name';

  @override
  String get settingsPhoneNumber => 'Phone Number';

  @override
  String get settingsRequired => 'Required';

  @override
  String get settingsSaveProfileChanges => 'Save Profile Changes';

  @override
  String get settingsProfileUpdated => 'Profile updated.';

  @override
  String get settingsPushTitle => 'Push Notifications';

  @override
  String get settingsPushSubtitle => 'Receive real-time alerts & broadcasts';

  @override
  String get settingsEmailTitle => 'Email Alerts';

  @override
  String get settingsEmailSubtitle => 'Weekly institutional summary reports';

  @override
  String get settingsFaqTitle => 'FAQ Support Center';

  @override
  String get settingsFaqSubtitle =>
      'Open direct ticket queries or review documentation online.';

  @override
  String get settingsSystemDetailsTitle => 'System Details';

  @override
  String get settingsVersionText => 'Version: 1.2.0 Premium Platform';

  @override
  String get settingsTeacherFallback => 'Teacher';

  @override
  String get settingsDepartmentNotSet => 'Department not set';

  @override
  String get settingsAssignedClasses => 'Assigned Classes';

  @override
  String get settingsNoClassesAssignedYet => 'No classes assigned yet';

  @override
  String settingsClassLabel(String cls) {
    return 'Class $cls';
  }

  @override
  String get settingsStudentsHandled => 'Students Handled';

  @override
  String get settingsResultsUploaded => 'Results Uploaded';

  @override
  String get settingsHomeworksAssigned => 'Homeworks Assigned';

  @override
  String get settingsPersonalAttendance => 'Personal Attendance';

  @override
  String get settingsProfessionalCredentials => 'Professional Credentials';

  @override
  String get settingsNotProvided => 'Not provided';

  @override
  String get settingsContactInformation => 'Contact Information';

  @override
  String get navHome => 'Home';

  @override
  String get navUsers => 'Users';

  @override
  String get navChat => 'Chat';

  @override
  String get navAnnounce => 'Announce';

  @override
  String get navAccount => 'Account';

  @override
  String get navAcademic => 'Academic';

  @override
  String get navStudents => 'Students';

  @override
  String get navSchedule => 'Schedule';

  @override
  String get navProfile => 'Profile';

  @override
  String get profileTitle => 'My Profile';

  @override
  String get profileUser => 'User';

  @override
  String get profileEmail => 'Email';

  @override
  String get profilePhone => 'Phone';

  @override
  String get profileClass => 'Class';

  @override
  String get profileRollNumber => 'Roll No.';

  @override
  String get profileDepartment => 'Department';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsDeleteAllTooltip => 'Delete all notifications';

  @override
  String get notificationsDeleteConfirmTitle => 'Delete all notifications?';

  @override
  String get notificationsDeleteConfirmBody =>
      'This will permanently delete all of your notifications. This cannot be undone.';

  @override
  String get notificationsAllCaughtUp => 'You\'re all caught up.';

  @override
  String get notificationsDefaultTitle => 'Notification';

  @override
  String get notificationsDeleteFailed => 'Failed to delete notifications.';

  @override
  String get notificationDetailTitle => 'Notification Details';

  @override
  String get notificationDeleteSingleConfirmTitle => 'Delete notification?';

  @override
  String get notificationDeleteSingleConfirmBody =>
      'Are you sure you want to delete this notification?';

  @override
  String get notificationActionOpen => 'Open';

  @override
  String get notificationDeletedSuccess => 'Notification deleted.';

  @override
  String get authTagline => 'Education Management Hub';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authEmailOrPhone => 'Email or Phone';

  @override
  String get authEmailOrPhoneRequired => 'Please enter your email or phone';

  @override
  String get authPassword => 'Password';

  @override
  String get authPasswordRequired => 'Please enter your password';

  @override
  String get authRememberMe => 'Remember me for 30 days';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authUnsupportedRole => 'Unsupported account role.';

  @override
  String get authInvalidCredentials => 'Invalid email/phone or password.';

  @override
  String get forgotPasswordTitle => 'Forgot Password';

  @override
  String get forgotPasswordSubtitle =>
      'Enter your email and we\'ll send you a password reset link valid for 30 minutes.';

  @override
  String get forgotPasswordDefaultSuccess =>
      'Password reset link sent to your email.';

  @override
  String get forgotPasswordDefaultFailure =>
      'Failed to send password reset request.';

  @override
  String get forgotPasswordNetworkError =>
      'Could not reach the server. Please check your connection.';

  @override
  String get forgotPasswordEmailLabel => 'Registered Email Address';

  @override
  String get forgotPasswordEmailRequired => 'Please enter your email address';

  @override
  String get forgotPasswordSendLink => 'Send Reset Link';

  @override
  String get forgotPasswordBackToSignIn => 'Back to Sign In';

  @override
  String get studentDashStudentFallback => 'Student';

  @override
  String studentDashGradeLabel(String grade, String section) {
    return 'Grade $grade-$section';
  }

  @override
  String get studentDashAbsenceAlertTitle => 'Absence Alert';

  @override
  String get studentDashAbsenceDefaultSubject => 'a class';

  @override
  String studentDashAbsenceMessage(String details) {
    return 'You were marked absent today for: $details.';
  }

  @override
  String get studentDashAttendanceUpdatedTitle => 'Attendance Updated';

  @override
  String studentDashPointsEarned(int points, int days) {
    return '$points pts earned — keep your $days day streak going!';
  }

  @override
  String get studentDashAttendanceLabel => 'Attendance';

  @override
  String studentDashRankLabel(String percentile) {
    return 'Current Rank • $percentile';
  }

  @override
  String get studentDashDayStreak => 'Day Streak';

  @override
  String get studentDashWeeklyConsistency => 'Weekly Consistency';

  @override
  String get studentDashPerformanceTrend => 'Performance Trend';

  @override
  String get studentDashNoAttendanceYet => 'No attendance recorded yet';

  @override
  String get studentDashNoTestResultsYet => 'No test results recorded yet';

  @override
  String get studentDashActionItems => 'Action Items';

  @override
  String get studentDashClassTests => 'Class Tests';

  @override
  String get studentDashCabinet => 'Cabinet';

  @override
  String get studentDashAchievements => 'Achievements';

  @override
  String get studentDashApply => 'Apply';

  @override
  String get studentDashLeaveRequest => 'Leave Request';

  @override
  String get studentDashScheduleValue => 'Schedule';

  @override
  String get studentDashLectures => 'Lectures';

  @override
  String get studentDashAttendanceRankers => 'Attendance Rankers';

  @override
  String get studentDashViewAll => 'View All';

  @override
  String get studentDashNoClassmatesYet => 'No classmates to rank yet';

  @override
  String get studentDashYou => 'You';

  @override
  String get studentDashYouBadge => 'YOU';

  @override
  String get studentDashNotRankedYet => 'Not ranked yet';

  @override
  String studentDashTopPercent(int pct) {
    return 'Top $pct%';
  }

  @override
  String get studentDashLegendTier => 'Legend Tier';

  @override
  String get studentDashEliteTier => 'Elite Tier';

  @override
  String get studentDashAspirantTier => 'Aspirant Tier';

  @override
  String get studentDashTrendTopper => 'Topper';

  @override
  String get studentDashTrendClassAvg => 'Class Avg';

  @override
  String get studentDashTrendPersonal => 'Personal';

  @override
  String get attendanceTrackerTitle => 'Attendance Tracker';

  @override
  String get attendanceGeneralSubject => 'General';

  @override
  String get attendancePercentageLabel => 'Attendance Percentage';

  @override
  String get attendanceCurrentRankLabel => 'Current Rank in Class';

  @override
  String get attendanceDaysPresent => 'Days Present';

  @override
  String get attendanceDaysAbsent => 'Days Absent';

  @override
  String get attendanceBadgeExcellent => 'Excellent Attendance';

  @override
  String get attendanceBadgePunctuality => 'Punctuality Pro';

  @override
  String get attendanceBadgePerfectMonth => 'Perfect Month Goal';

  @override
  String get attendanceMonthlyTrend => 'Monthly Attendance Trend';

  @override
  String get attendanceNoHistoryYet => 'No attendance history yet';

  @override
  String get attendanceSubjectPerformance => 'Subject Performance';

  @override
  String get attendanceCalendarTitle => 'Attendance Calendar';

  @override
  String get resultsPerformanceTitle => 'Student Performance';

  @override
  String resultsRollLabel(String rollNumber) {
    return 'Roll #$rollNumber';
  }

  @override
  String resultsGradeLabel(String grade, String section) {
    return 'Grade $grade-$section';
  }

  @override
  String get resultsCurrentRank => 'Current Rank';

  @override
  String get resultsAvgMarks => 'Avg Marks';

  @override
  String get resultsTimeframeLabel => 'TIMEFRAME';

  @override
  String get resultsRangeAllTime => 'All Time';

  @override
  String get resultsRangeLast30 => 'Last 30 Days';

  @override
  String get resultsRangeSemester => 'Current Term / Semester';

  @override
  String get resultsRangeCustom => 'Custom Date Range';

  @override
  String get resultsFrom => 'From';

  @override
  String get resultsTo => 'To';

  @override
  String get resultsLast5 => 'Last 5';

  @override
  String get resultsLast10 => 'Last 10';

  @override
  String get resultsAll => 'All';

  @override
  String get resultsHighest => 'Highest';

  @override
  String get resultsRankLabel => 'Rank';

  @override
  String get resultsTotalTests => 'Total Tests';

  @override
  String get resultsMarksTrend => 'Marks Trend';

  @override
  String get resultsYou => 'You';

  @override
  String get resultsRecentPerformance => 'Recent Test Performance';

  @override
  String get resultsNoRecordsYet => 'No test records found yet.';

  @override
  String resultsTopPercentOfClass(String pct) {
    return 'Top $pct% of Class';
  }

  @override
  String get achievementsCabinetTitle => 'Achievement Cabinet';

  @override
  String get achievementsPoints => 'Points';

  @override
  String get achievementsBadges => 'Badges';

  @override
  String get achievementsBadgeCabinetHeader => 'Badge Cabinet';

  @override
  String get achievementsBadgeExcellentAttendanceDesc =>
      'Maintain 90%+ attendance';

  @override
  String achievementsBadgeStreakTitle(int days) {
    return '$days-Day Streak';
  }

  @override
  String get achievementsBadgeStreakDesc => 'Keep showing up consistently';

  @override
  String get achievementsBadgePunctualityDesc => 'Zero late marks on record';

  @override
  String get achievementsBadgePerfectMonthDesc =>
      'Hit 99%+ attendance in a month';

  @override
  String get achievementsBadgeTopPerformerTitle => 'Top Performer';

  @override
  String get achievementsBadgeTopPerformerDesc =>
      'Average score of 90% or higher';

  @override
  String get achievementsBadgeConsistentTitle => 'Consistent Achiever';

  @override
  String get achievementsBadgeConsistentDesc =>
      'Average score of 80% or higher';

  @override
  String get achievementsBadgeClassTopperTitle => 'Class Topper';

  @override
  String get achievementsBadgeClassTopperDesc => 'Rank #1 in your grade';

  @override
  String get achievementsBadgeLegendTitle => 'Legend Status';

  @override
  String get achievementsBadgeLegendDesc => 'Reach Legend Tier overall';

  @override
  String get homeworkHubTitle => 'Homework Hub';

  @override
  String get homeworkLoadFailed =>
      'Failed to load assigned homework assignments.';

  @override
  String get homeworkLinkOpenFailed => 'Could not open this link.';

  @override
  String homeworkAssignedTasksTab(int count) {
    return 'Assigned Tasks ($count)';
  }

  @override
  String homeworkPastDeadlinesTab(int count) {
    return 'Past Deadlines ($count)';
  }

  @override
  String get homeworkNoActive =>
      'Yay! No active homework assignments assigned.';

  @override
  String get homeworkNoExpired => 'No expired assignments.';

  @override
  String get homeworkExpiredLabel => 'Expired';

  @override
  String get homeworkDueLabel => 'Due';

  @override
  String get homeworkOpenReferenceLink => 'Open Reference Link';

  @override
  String get homeworkAttachedFiles => 'ATTACHED FILES';

  @override
  String get homeworkAttachmentFallback => 'Attachment';

  @override
  String get scheduleLectureCalendarTitle => 'Lecture Calendar';

  @override
  String scheduleForDate(String date) {
    return 'Schedules for $date';
  }

  @override
  String get scheduleNoLectures => 'No lectures scheduled for this date.';

  @override
  String scheduleRoomLabel(String room) {
    return 'Room $room';
  }

  @override
  String scheduleProfLabel(String name) {
    return 'Prof: $name';
  }

  @override
  String get leaveRequestTitle => 'Leave Request';

  @override
  String get leaveReasonRequired =>
      'Please enter a reason for your leave request.';

  @override
  String get leaveDatesRequired => 'Please select both start and end dates.';

  @override
  String get leaveDateRequired => 'Please select a date.';

  @override
  String get leaveSubmitSuccess => 'Leave request submitted successfully!';

  @override
  String get leaveSubmitFailed => 'Failed to submit leave request.';

  @override
  String get leaveRequestLeaveHeader => 'Request Leave';

  @override
  String get leaveModeMultipleDays => 'Multiple Days';

  @override
  String get leaveModeSingleDay => 'Single Day';

  @override
  String get leaveFromDate => 'From Date';

  @override
  String get leaveToDate => 'To Date';

  @override
  String get leaveSelectDate => 'Select Date';

  @override
  String get leaveReasonLabel => 'Reason for Leave';

  @override
  String get leaveReasonHint =>
      'Describe the reason for leave (medical, personal, family emergency, etc.)';

  @override
  String get leaveSubmitting => 'Submitting...';

  @override
  String get leaveSubmitButton => 'Submit Leave Request';

  @override
  String get leaveHistoryHeader => 'Leave History';

  @override
  String get leaveFilterAll => 'All';

  @override
  String get leaveFilterPending => 'Pending';

  @override
  String get leaveNoRequestsFound => 'No leave requests found.';

  @override
  String get academicHubTitle => 'Academic Hub';

  @override
  String get academicHubStudyMaterial => 'Study Material';

  @override
  String get academicHubTestsAnswerKeys => 'Tests & Answer Keys';

  @override
  String get academicHubGradesResults => 'Grades & Results';

  @override
  String get academicHubPerformanceReports => 'Performance Reports';

  @override
  String get academicHubLectureCalendar => 'Lecture Calendar';

  @override
  String get academicHubHomework => 'Homework';

  @override
  String get studyMaterialTitle => 'Study Material';

  @override
  String get studyMaterialResourceOpenFailed => 'Could not open this resource.';

  @override
  String get studyMaterialNoneFound =>
      'No study material found for your class.';

  @override
  String studyMaterialClassLabel(String grade) {
    return 'Class $grade';
  }

  @override
  String studyMaterialFileLabel(String filename) {
    return 'File: $filename';
  }

  @override
  String studyMaterialUploadedLabel(String date) {
    return 'Uploaded: $date';
  }

  @override
  String get studyMaterialViewResource => 'View Resource';

  @override
  String get reportsPerformanceReportsTitle => 'Performance Reports';

  @override
  String get reportsExportPdf => 'Export PDF';

  @override
  String get reportsExportCsv => 'Export CSV';

  @override
  String get reportsDetailedAttendanceReportTitle =>
      'Detailed Attendance Report';

  @override
  String get reportsTotalDays => 'Total Days';

  @override
  String get reportsPresentDays => 'Present Days';

  @override
  String get reportsAbsentDays => 'Absent Days';

  @override
  String get reportsAttendanceRate => 'Attendance Rate';

  @override
  String get reportsMonthlyBreakdownHeading => 'Monthly Breakdown';

  @override
  String get reportsColMonth => 'Month';

  @override
  String get reportsColPresent => 'Present';

  @override
  String get reportsColAbsent => 'Absent';

  @override
  String get reportsColRate => 'Rate';

  @override
  String reportsGradeSectionRoll(String grade, String section, String roll) {
    return 'Grade $grade-$section • Roll #$roll';
  }

  @override
  String reportsPeriodLabel(String start, String end) {
    return 'Period: $start - $end';
  }

  @override
  String get testsTitle => 'Tests & Answer Keys';

  @override
  String get testsOpenFileFailed => 'Could not open this file.';

  @override
  String get testsNoneFound => 'No test keys found for your class.';

  @override
  String testsUploadedOn(String date) {
    return 'Uploaded on: $date';
  }

  @override
  String get testsQuestionPaper => 'Question Paper';

  @override
  String get testsAnswerKey => 'Answer Key';

  @override
  String get teacherDashTotalStudents => 'Total Students';

  @override
  String get teacherDashPresentToday => 'Present Today';

  @override
  String teacherDashPresentTodayWithCaption(String caption) {
    return 'Present Today • $caption';
  }

  @override
  String get teacherDashAverageAttd => 'Average Attd.';

  @override
  String get teacherDashLeaveRequests => 'Leave Requests';

  @override
  String get teacherDashAssignHomework => 'Assign Homework';

  @override
  String get teacherDashRecordMarks => 'Record Marks';

  @override
  String get teacherDashClassPerformanceOverview =>
      'Class Performance Overview';

  @override
  String get teacherDashWeeklyClassAttendance => 'Weekly Class Attendance';

  @override
  String get teacherDashAcademicsPerformance => 'Academics Performance';

  @override
  String get teacherDashWeeklyAttendance => 'Weekly Attendance';

  @override
  String get teacherDashTodayScheduleHeader => 'Today\'s Class Schedule';

  @override
  String get teacherDashStudentPerformers => 'Student Performers';

  @override
  String get teacherDashTop3Students => 'TOP 3 STUDENTS';

  @override
  String get teacherDashBottom3Students => 'BOTTOM 3 STUDENTS';

  @override
  String get teacherDashLowAttendance => 'Low Attendance';

  @override
  String teacherDashOverallAttendance(String pct) {
    return '$pct Overall Attendance';
  }

  @override
  String get teacherDashStatusCritical => 'CRITICAL';

  @override
  String get teacherDashStatusWarning => 'WARNING';

  @override
  String teacherDashPresentCaption(String classKey, String subject) {
    return 'Class $classKey · $subject';
  }

  @override
  String get teacherAttendanceTitle => 'Attendance';

  @override
  String get teacherAttendanceModeStudents => 'Student Attendance';

  @override
  String teacherAttendanceNotAssigned(String subject, String className) {
    return 'You are not assigned to teach $subject in $className.';
  }

  @override
  String get teacherAttendanceLoadError => 'Error loading students list.';

  @override
  String get teacherAttendanceSubmitSuccess =>
      'Attendance submitted successfully!';

  @override
  String get teacherAttendanceSubmitFailed =>
      'Failed to submit attendance records.';

  @override
  String get teacherAttendanceNoClassesAssigned =>
      'No classes/subjects assigned to your profile yet.';

  @override
  String get teacherAttendanceSearchHint =>
      'Search student name or roll number...';

  @override
  String teacherAttendanceAlreadyTaken(String cls, String subject) {
    return 'Attendance already taken for Class $cls — $subject.';
  }

  @override
  String get teacherAttendanceNoStudentsFound =>
      'No students found matching filters.';

  @override
  String get teacherAttendanceAddComplaint => 'Add complaint';

  @override
  String teacherAttendanceAddComplaintCount(int count) {
    return 'Add complaint ($count)';
  }

  @override
  String get teacherAttendancePresentLabel => 'PRESENT';

  @override
  String get teacherAttendanceAbsentLabel => 'ABSENT';

  @override
  String get teacherAttendanceTaken => 'Attendance Taken';

  @override
  String get teacherAttendanceSubmit => 'Submit Attendance';

  @override
  String get teacherAttendanceCurrentRequests => 'Current Requests';

  @override
  String get teacherAttendanceApprovedRequests => 'Approved Requests';

  @override
  String get teacherAttendancePastRequests => 'Past Requests';

  @override
  String get teacherAttendanceNoPendingLeave => 'No pending leave requests.';

  @override
  String get teacherAttendanceNoApprovedLeave => 'No approved leave requests.';

  @override
  String get teacherAttendanceNoPastLeave => 'No past leave requests.';

  @override
  String teacherAttendanceRemarksUpdated(String name) {
    return 'Remarks updated for $name';
  }

  @override
  String get teacherAttendanceAddComplaintTitle => 'Add Complaint';

  @override
  String teacherAttendanceComplaintsCleared(String name) {
    return 'Complaints cleared for $name';
  }

  @override
  String teacherAttendanceComplaintSaved(String name) {
    return 'Complaint saved for $name';
  }

  @override
  String get teacherAttendanceSaveComplaint => 'Save Complaint';

  @override
  String get teacherComplaintTalksInClass => 'Talks in Class';

  @override
  String get teacherComplaintNotAttentive => 'Does Not Pay Attention';

  @override
  String get teacherComplaintBadBehavior => 'Bad Behavior';

  @override
  String get teacherComplaintHomeworkNotDone => 'Homework Not Done';

  @override
  String get teacherComplaintNotEnoughPractice => 'Not Enough Practice';

  @override
  String get teacherComplaintNotesNotProper => 'Notes Not Proper';

  @override
  String get teacherComplaintImproperDress => 'Improper Dress';

  @override
  String get teacherComplaintComesLate => 'Comes Late';

  @override
  String get teacherComplaintOther => 'Other Complaint';

  @override
  String get teacherComplaintOtherHint => 'Enter custom complaint...';

  @override
  String teacherAttendanceRollClassLabel(
      String roll, String grade, String section) {
    return 'Roll #$roll • Class $grade-$section';
  }

  @override
  String teacherAttendanceAbsentSinceDays(int days) {
    return 'Absent since $days days';
  }

  @override
  String teacherAttendanceOnApprovedLeaveSince(String date) {
    return 'On approved leave since $date';
  }

  @override
  String get teacherAttendanceAttendanceRate => 'ATTENDANCE RATE';

  @override
  String get teacherAttendanceAcademicRank => 'ACADEMIC RANK';

  @override
  String get teacherAttendanceNA => 'N/A';

  @override
  String teacherAttendanceTestsUploaded(String count) {
    return 'Tests Uploaded: $count';
  }

  @override
  String get teacherAttendanceFamilyContactInfo => 'Family Contact Info';

  @override
  String get teacherAttendanceFather => 'Father';

  @override
  String get teacherAttendanceMother => 'Mother';

  @override
  String get teacherAttendancePrivateNotes => 'Teacher Private Notes';

  @override
  String get teacherAttendanceNotesHint =>
      'Enter notes about behavior or remedial';

  @override
  String get teacherAttendanceSaveRemarks => 'Save Remarks';

  @override
  String get teacherLeaveTitle => 'Leave';

  @override
  String get teacherLeaveTabStudent => 'Student Leaves';

  @override
  String get teacherLeaveTabApply => 'Apply for Leave';

  @override
  String get teacherLeaveNoStudentRequests =>
      'No student leave requests found.';

  @override
  String teacherLeaveStudentLabel(String type) {
    return 'Student • $type';
  }

  @override
  String get teacherLeaveReject => 'Reject';

  @override
  String get teacherLeaveApprove => 'Approve';

  @override
  String get teacherLeaveRequestDetails => 'Request Details';

  @override
  String get teacherLeaveTypeSick => 'Sick Leave';

  @override
  String get teacherLeaveTypeCasual => 'Casual Leave';

  @override
  String get teacherLeaveTypeEmergency => 'Emergency Leave';

  @override
  String get teacherLeaveTypeOther => 'Other';

  @override
  String get teacherLeaveStartDate => 'Start Date';

  @override
  String get teacherLeaveEndDate => 'End Date';

  @override
  String get teacherLeaveReasonRequired => 'Please state your reason for leave';

  @override
  String get teacherLeaveSelectStartFirst =>
      'Please select a start date first.';

  @override
  String get teacherLeaveFillAllFields =>
      'Please fill all fields and select dates.';

  @override
  String get teacherLeaveSubmitFailedConnectivity =>
      'Failed to submit leave. Please check connectivity.';

  @override
  String get teacherLeaveActionApproved => 'Leave request approved.';

  @override
  String get teacherLeaveActionRejected => 'Leave request rejected.';

  @override
  String get teacherLeaveActionFailed => 'Failed to update leave request.';

  @override
  String get teacherLeaveNoPastRequests => 'No past leave requests found.';

  @override
  String teacherLeaveDurationLabel(String start, String end) {
    return 'Duration: $start to $end';
  }

  @override
  String teacherLeaveDateRangeLabel(String start, String end) {
    return '$start to $end';
  }

  @override
  String get teacherLeaveDefaultReason => 'Leave Request';

  @override
  String get teacherLeaveUnknownName => 'Unknown';

  @override
  String get teacherStudyMaterialUploadHeader => 'Upload New Study Resource';

  @override
  String get teacherStudyMaterialResourceTitle => 'Resource Title';

  @override
  String get teacherStudyMaterialResourceTitleHint =>
      'e.g. Calculus Introduction Slides';

  @override
  String get teacherStudyMaterialNoClassesYet => 'No classes yet';

  @override
  String get teacherStudyMaterialChooseClass => 'Choose class';

  @override
  String get teacherStudyMaterialTargetClass => 'Target Class';

  @override
  String get teacherStudyMaterialNoSubjectsYet => 'No subjects yet';

  @override
  String get teacherStudyMaterialChooseSubject => 'Choose subject';

  @override
  String get teacherStudyMaterialSubjectLabel => 'Subject';

  @override
  String get teacherStudyMaterialChooseFile => 'Choose Resource File';

  @override
  String get teacherStudyMaterialPasteLink => 'Or Paste a Link';

  @override
  String get teacherStudyMaterialLinkHint => 'https://example.com/article';

  @override
  String get teacherStudyMaterialFileOrLinkHint =>
      'Provide a file, a link, or both — at least one is required.';

  @override
  String get teacherStudyMaterialFetchingPreview => 'Fetching link preview...';

  @override
  String get teacherStudyMaterialPublish => 'Publish Study Material';

  @override
  String get teacherStudyMaterialTitleLinkRequired =>
      'Please enter a title and either choose a file or paste a link.';

  @override
  String get teacherStudyMaterialClassSubjectRequired =>
      'Please choose a target class and subject.';

  @override
  String get teacherStudyMaterialUploadSuccess =>
      'Study material uploaded successfully!';

  @override
  String get teacherStudyMaterialUploadFailed => 'Failed to upload material.';

  @override
  String get teacherStudyMaterialAvailableResources => 'Available Resources';

  @override
  String get teacherStudyMaterialNoneFound => 'No study material found.';

  @override
  String get teacherStudyMaterialDownload => 'Download';

  @override
  String get teacherTestsPublishHeader => 'Publish Question Papers / Keys';

  @override
  String get teacherTestsTestTitle => 'Test Title';

  @override
  String get teacherTestsTestTitleHint => 'e.g. Physics Midterm Examination';

  @override
  String get teacherTestsQuestionPaperOptional => 'Question Paper (optional)';

  @override
  String get teacherTestsAnswerKeyOptional => 'Answer Key (optional)';

  @override
  String get teacherTestsUploadButton => 'Upload Test & Keys';

  @override
  String get teacherTestsTitleFileRequired =>
      'Enter a title and choose at least one file.';

  @override
  String get teacherTestsPublishSuccess =>
      'Test & keys published successfully!';

  @override
  String get teacherTestsPublishFailed => 'Failed to publish test.';

  @override
  String get teacherTestsPapersKeysHeader => 'Test Papers & Answer Keys';

  @override
  String get teacherTestsNoneFound => 'No test keys found.';

  @override
  String get teacherHomeworkTitle => 'Homework Assignments';

  @override
  String get teacherHomeworkPickerFailed =>
      'Couldn\'t open the picker. Please try again.';

  @override
  String get teacherHomeworkTitleDateRequired =>
      'Please enter a title and select a due date.';

  @override
  String get teacherHomeworkAttachmentUploadFailed =>
      'Failed to upload attachment(s). Please try again.';

  @override
  String get teacherHomeworkUpdateSuccess => 'Homework updated successfully!';

  @override
  String get teacherHomeworkAssignSuccess => 'Homework assigned successfully!';

  @override
  String get teacherHomeworkUpdateFailed => 'Failed to update homework.';

  @override
  String get teacherHomeworkAssignFailed => 'Failed to assign homework.';

  @override
  String get teacherHomeworkDeleteTitle => 'Delete Assignment';

  @override
  String get teacherHomeworkDeleteConfirm =>
      'Are you sure you want to delete this homework assignment?';

  @override
  String get teacherHomeworkDeletedMsg => 'Assignment deleted.';

  @override
  String get teacherHomeworkDeleteFailed => 'Failed to delete assignment.';

  @override
  String get teacherHomeworkLoadedToForm =>
      'Loaded assignment parameters to form.';

  @override
  String get teacherHomeworkNoAssignmentPrereq =>
      'You need at least one assigned class and subject before assigning homework.';

  @override
  String teacherHomeworkActiveTab(int count) {
    return 'Active ($count)';
  }

  @override
  String teacherHomeworkPastTab(int count) {
    return 'Past ($count)';
  }

  @override
  String get teacherHomeworkNoActiveAssigned => 'No active homework assigned.';

  @override
  String get teacherHomeworkNoExpiredFound => 'No expired assignments found.';

  @override
  String get teacherHomeworkEditHeader => 'Edit Homework';

  @override
  String get teacherHomeworkClassLabel => 'Class';

  @override
  String get teacherHomeworkTitleLabel => 'Homework Title';

  @override
  String get teacherHomeworkTitleHint => 'e.g. Calculus Practice Set 4';

  @override
  String get teacherHomeworkDescriptionLabel => 'Description';

  @override
  String get teacherHomeworkDescriptionHint =>
      'Provide description of questions or materials to refer...';

  @override
  String get teacherHomeworkDueDateLabel => 'Due Date';

  @override
  String get teacherHomeworkSelectDate => 'Select date';

  @override
  String get teacherHomeworkReferenceLinkLabel =>
      'Reference Link / URL (Optional)';

  @override
  String get teacherHomeworkReferenceLinkHint =>
      'e.g. https://docs.google.com/...';

  @override
  String get teacherHomeworkAttachmentsOptional => 'ATTACHMENTS (OPTIONAL)';

  @override
  String get teacherHomeworkDocument => 'Document';

  @override
  String get teacherHomeworkGallery => 'Gallery';

  @override
  String get teacherHomeworkUploading => 'Uploading...';

  @override
  String get teacherHomeworkUpdateButton => 'Update Homework';

  @override
  String teacherHomeworkNoOptionsYet(String label) {
    return 'No $label yet';
  }

  @override
  String teacherHomeworkGradeSectionLabel(String grade, String section) {
    return 'Grade $grade • Sec $section';
  }

  @override
  String get teacherHomeworkEdit => 'Edit';

  @override
  String get teacherHomeworkReuse => 'Reuse';

  @override
  String get teacherMarksTitle => 'Record Marks';

  @override
  String get teacherMarksTestTitleRequired => 'Please enter a test title.';

  @override
  String get teacherMarksMarksRequired =>
      'Please enter marks for at least one student.';

  @override
  String teacherMarksRecordedSuccess(int count) {
    return 'Scores recorded successfully for $count students!';
  }

  @override
  String get teacherMarksRecordFailed => 'Failed to record scores.';

  @override
  String get teacherMarksTestTitleLabel => 'Test Title';

  @override
  String get teacherMarksTestTitleHint => 'e.g. Unit Test 3';

  @override
  String get teacherMarksTotalMarksLabel => 'Total Marks';

  @override
  String get teacherMarksTestDateLabel => 'Test Date';

  @override
  String get teacherMarksClassAvg => 'Class Avg';

  @override
  String get teacherMarksCompleted => 'Completed';

  @override
  String get teacherMarksClassRosterHeader => 'Class Roster';

  @override
  String teacherMarksNoStudentsEnrolled(String cls, String subject) {
    return 'No students in Class $cls are enrolled in $subject.';
  }

  @override
  String get teacherMarksPublishing => 'Publishing...';

  @override
  String get teacherMarksPublishResults => 'Publish Results';

  @override
  String get teacherMarksRecentTestsHeader => 'Recent Tests for This Class';

  @override
  String teacherMarksSubmissionsCount(int count) {
    return '$count submissions';
  }

  @override
  String teacherMarksAvgSuffix(String pct) {
    return '$pct% avg';
  }

  @override
  String get teacherScheduleNoClassesAssigned =>
      'No classes assigned to you yet.';

  @override
  String get teacherScheduleEditLecture => 'Edit Lecture';

  @override
  String get teacherScheduleAddLecture => 'Add Lecture';

  @override
  String get teacherScheduleLectureTitle => 'Lecture Title';

  @override
  String teacherScheduleStartLabel(String time) {
    return 'Start: $time';
  }

  @override
  String teacherScheduleEndLabel(String time) {
    return 'End: $time';
  }

  @override
  String get teacherScheduleRoomOptional => 'Room (optional)';

  @override
  String get teacherScheduleSaveChanges => 'Save Changes';

  @override
  String get teacherScheduleScheduleLecture => 'Schedule Lecture';

  @override
  String get teacherScheduleAddEvent => 'Add Event';

  @override
  String get teacherScheduleNeedClassSubject =>
      'You need at least one assigned class and subject before scheduling a lecture.';

  @override
  String get teacherStudentsTitle => 'Manage Students';

  @override
  String get teacherStudentsTabAdd => 'Add Students';

  @override
  String get teacherStudentsTabManage => 'Manage';

  @override
  String get teacherStudentsTabImport => 'Import Students';

  @override
  String get teacherStudentsConfirmTitle => 'Confirm';

  @override
  String teacherStudentsDeleteSelectedConfirm(int count) {
    return 'Delete $count selected student(s)? This cannot be undone.';
  }

  @override
  String get teacherStudentsDeleteOneConfirm =>
      'Delete this student? This cannot be undone.';

  @override
  String teacherStudentsDeletedSelected(int count) {
    return 'Deleted $count student(s).';
  }

  @override
  String get teacherStudentsDeleteSomeFailed =>
      'Some students could not be deleted.';

  @override
  String get teacherStudentsDeletedOne => 'Student deleted.';

  @override
  String get teacherStudentsDeleteOneFailed => 'Failed to delete student.';

  @override
  String get teacherStudentsUpdated => 'Student updated.';

  @override
  String get teacherStudentsUpdateFailed => 'Failed to update student.';

  @override
  String teacherStudentsAddedSelected(int count) {
    return 'Added $count student(s) to your roster.';
  }

  @override
  String get teacherStudentsAddSomeFailed =>
      'Some students could not be added.';

  @override
  String get teacherStudentsFirstNameRequired => 'First name is required.';

  @override
  String get teacherStudentsLastNameRequired => 'Last name is required.';

  @override
  String get teacherStudentsPhoneRequired => 'Phone number is required.';

  @override
  String get teacherStudentsRollRequired => 'Roll number is required.';

  @override
  String teacherStudentsAddedOne(String first, String last) {
    return 'Added $first $last.';
  }

  @override
  String get teacherStudentsAddFailed => 'Failed to add student.';

  @override
  String get teacherStudentsNoValidRows =>
      'No valid student rows found in that file. Make sure it has recognizable headers like \'First Name\', \'Last Name\', and \'Roll Number\'.';

  @override
  String get teacherStudentsParseFailed =>
      'Failed to parse file. Please check the format and try again.';

  @override
  String teacherStudentsImportedCount(int success, int total) {
    return 'Imported $success of $total student(s).';
  }

  @override
  String get teacherStudentsBulkImportFailed => 'Bulk import failed.';

  @override
  String teacherStudentsClassesLabel(String list) {
    return 'Classes: $list';
  }

  @override
  String teacherStudentsDeleteCount(int count) {
    return 'Delete ($count)';
  }

  @override
  String get teacherStudentsNoneInClassSubject =>
      'No students in your class/subject yet — add new students or import existing ones.';

  @override
  String teacherStudentsRollGradeSubjects(
      String roll, String grade, String section, String subjects) {
    return 'Roll #$roll • $grade-$section • $subjects';
  }

  @override
  String get teacherStudentsImportSubtitle =>
      'Students in your classes not yet in your subject roster.';

  @override
  String get teacherStudentsAdding => 'Adding...';

  @override
  String teacherStudentsAddCount(int count) {
    return 'Add ($count)';
  }

  @override
  String get teacherStudentsNoneToImport =>
      'No students left to import — everyone in your assigned classes is already in your subject roster.';

  @override
  String teacherStudentsClassGroupLabel(String classKey) {
    return 'Class $classKey';
  }

  @override
  String get teacherStudentsSelectAll => 'Select all';

  @override
  String teacherStudentsAddedBySuffix(String name) {
    return ' • Added by $name';
  }

  @override
  String get teacherStudentsAddAStudent => 'Add a Student';

  @override
  String get teacherStudentsAddAStudentDesc =>
      'Create a single new student in one of your assigned classes';

  @override
  String get teacherStudentsFirstName => 'First name';

  @override
  String get teacherStudentsLastName => 'Last name';

  @override
  String get teacherStudentsEmailOptional => 'Email (optional)';

  @override
  String get teacherStudentsPhone => 'Phone';

  @override
  String get teacherStudentsPasswordOptionalDesc =>
      'Password (optional — defaults to phone/roll no.)';

  @override
  String get teacherStudentsRollNumber => 'Roll number';

  @override
  String get teacherStudentsRollOptional => 'Roll Number (optional)';

  @override
  String get teacherStudentsFatherOptional => 'Father\'s name (optional)';

  @override
  String get teacherStudentsMotherOptional => 'Mother\'s name (optional)';

  @override
  String get teacherStudentsParentGuardian =>
      'Parent / Guardian Name (optional)';

  @override
  String get teacherStudentsAddStudentButton => 'Add Student';

  @override
  String get teacherStudentsBulkUploadHeader => 'Bulk Upload via CSV';

  @override
  String get teacherStudentsBulkUploadDesc =>
      'Export Excel sheets as CSV before uploading';

  @override
  String get teacherStudentsChooseCsv => 'Choose CSV File';

  @override
  String teacherStudentsRowsParsed(int count) {
    return '$count rows parsed';
  }

  @override
  String teacherStudentsImportCount(int count) {
    return 'Import ($count)';
  }

  @override
  String get teacherStudentsImporting => 'Importing...';

  @override
  String teacherStudentsRowSummary(
      String first, String last, String roll, String grade, String section) {
    return '$first $last • Roll #$roll • $grade-$section';
  }

  @override
  String get teacherStudentsRowAdded => 'Added';

  @override
  String get teacherStudentsRowFailed => 'Failed';

  @override
  String get teacherStudentsPhoneOptional => 'Phone (optional)';

  @override
  String get teacherStudentsPasswordDefaultRoll =>
      'Password (defaults to roll no.)';

  @override
  String get teacherStudentsEditStudent => 'Edit Student';

  @override
  String get teacherStudentsAddStudents => 'Add Student(s)';

  @override
  String get teacherStudentsAddAnother => 'Add another';

  @override
  String get teacherStudentsSaving => 'Saving...';

  @override
  String teacherStudentsAddNStudents(int count) {
    return 'Add $count Student(s)';
  }

  @override
  String get teacherReportsNoAssignments =>
      'No classes or subjects are assigned to your profile yet.';

  @override
  String get teacherReportsClassSubjectHeader => 'Class & Subject';

  @override
  String get teacherReportsYourClasses => 'YOUR CLASSES';

  @override
  String get teacherReportsYourSubjects => 'YOUR SUBJECTS';

  @override
  String get teacherReportsClassReports => 'Class Reports';

  @override
  String teacherReportsClassSubjectLine(String cls, String subject) {
    return 'Class $cls — $subject';
  }

  @override
  String get teacherReportsDetailedClassReport => 'Detailed Class Report';

  @override
  String get teacherReportsIndividualReports => 'Individual Reports';

  @override
  String get teacherReportsIndividualReportsDesc =>
      'Generate a detailed report for a specific student';

  @override
  String get teacherReportsFeaturesHeader => 'FEATURES';

  @override
  String get teacherReportsFeature1 => 'Monthly attendance breakdown';

  @override
  String get teacherReportsFeature2 => 'Visual attendance pattern';

  @override
  String get teacherReportsFeature3 => 'Test results & subject scores';

  @override
  String get teacherReportsFeature4 => 'Parent contact information';

  @override
  String get teacherReportsFeature5 => 'Attendance alerts & recommendations';

  @override
  String get teacherReportsStudentReportButton => 'Student Report';

  @override
  String teacherReportsClassReportTitle(String cls, String subject) {
    return 'Class Report — Class $cls ($subject)';
  }

  @override
  String get teacherReportsSchoolDays => 'School Days';

  @override
  String get teacherReportsTestsRecorded => 'Tests Recorded';

  @override
  String get teacherReportsTestAverage => 'Test Average';

  @override
  String get teacherReportsAttendanceHeading => 'Attendance';

  @override
  String get teacherReportsColStudent => 'Student';

  @override
  String get teacherReportsTestResultsHeading => 'Test Results';

  @override
  String get teacherReportsColTestsTaken => 'Tests Taken';

  @override
  String get teacherReportsColAverageScore => 'Average Score';

  @override
  String get teacherReportsAttendanceDistribution => 'Attendance Distribution';

  @override
  String get teacherReportsExcellent => 'Excellent';

  @override
  String get teacherReportsGood => 'Good';

  @override
  String get teacherReportsAttention => 'Attention';

  @override
  String teacherReportsTestResultsSubject(String subject) {
    return 'Test Results — $subject';
  }

  @override
  String get teacherReportsNoTestResultsClass =>
      'No test results recorded yet for this class/subject.';

  @override
  String get teacherReportsClassAverage => 'Class Average';

  @override
  String teacherReportsAttendancePerformance(String cls) {
    return 'Class $cls Attendance Performance';
  }

  @override
  String get teacherReportsNoStudentsForClass =>
      'No students found for this class.';

  @override
  String get teacherReportsCalendarHeading => 'Class Attendance Calendar';

  @override
  String get teacherReportsCalendarHint =>
      'Tap any date to view student attendance status for that date';

  @override
  String get teacherReportsHighLegend => 'High (≥85%)';

  @override
  String get teacherReportsModerateLegend => 'Moderate';

  @override
  String get teacherReportsLowLegend => 'Low (<60%)';

  @override
  String get teacherReportsNoRecordLegend => 'No Record';

  @override
  String teacherReportsAttendanceDateTitle(String date) {
    return 'Attendance — $date';
  }

  @override
  String get teacherReportsPresentWord => 'Present';

  @override
  String get teacherReportsAbsentWord => 'Absent';

  @override
  String get teacherReportsOnLeaveWord => 'On Leave';

  @override
  String get teacherReportsNoRecordWord => 'No Record';

  @override
  String get teacherReportsStudentRosterHeader => 'STUDENT ROSTER';

  @override
  String get teacherReportsNoStudentsInClass => 'No students in this class.';

  @override
  String teacherReportsTestsCountSuffix(int count) {
    return '$count test(s) taken';
  }

  @override
  String teacherReportsDaysPresentSuffix(int present, int total) {
    return '$present/$total days present';
  }

  @override
  String get teacherReportsAttendanceBelow75 =>
      'Attendance below 75%. Consider a parent meeting.';

  @override
  String get teacherReportsIndividualStudentReport =>
      'Individual Student Report';

  @override
  String get teacherReportsIndividualReportSubtitle =>
      'Attendance & test results for a specific student';

  @override
  String get teacherReportsStandardLabel => 'STANDARD';

  @override
  String teacherReportsStandardValue(String std) {
    return 'Standard $std';
  }

  @override
  String get teacherReportsSubjectLabel => 'SUBJECT';

  @override
  String get teacherReportsStudentLabel => 'STUDENT';

  @override
  String get teacherReportsChooseStudent => 'Choose student...';

  @override
  String get teacherReportsSelectStudentPrompt =>
      'Select a student to generate their individual report';

  @override
  String teacherReportsStandardPhoneLine(String std, String phone) {
    return 'Standard $std  •  $phone';
  }

  @override
  String teacherReportsIndividualReportTitle(String name) {
    return 'Individual Report — $name';
  }

  @override
  String teacherReportsStandardSubjectPeriod(
      String std, String subject, String start, String end) {
    return 'Standard $std — $subject  •  $start to $end';
  }

  @override
  String get teacherReportsAverageScore => 'Average Score';

  @override
  String teacherReportsNoTestResultsForStudent(String subject) {
    return 'No test results recorded for this student in $subject.';
  }

  @override
  String get teacherReportsAttendanceBelow75Student =>
      'This student\'s attendance is below 75%. Consider scheduling a parent meeting.';

  @override
  String get teacherReportsColTest => 'Test';

  @override
  String get teacherReportsColType => 'Type';

  @override
  String get teacherReportsColMarks => 'Marks';

  @override
  String get teacherReportsColPercentage => 'Percentage';

  @override
  String get teacherReportsColGrade => 'Grade';

  @override
  String get teacherReportsColDate => 'Date';

  @override
  String get adminDashAdminFallback => 'Admin';

  @override
  String get adminDashScopeOverall => 'Overall';

  @override
  String get adminDashScopeClass => 'Class';

  @override
  String get adminDashScopeTeacher => 'Teacher';

  @override
  String get adminDashAuditChatLogs => 'Audit Chat Logs';

  @override
  String get adminDashAuditSmsLogs => 'Audit SMS Logs';

  @override
  String get adminDashClassSchedules => 'Class Schedules';

  @override
  String adminDashComingSoon(String feature) {
    return '$feature is coming soon.';
  }

  @override
  String get adminDashScheduleManagement => 'Schedule management';

  @override
  String get adminDashAttendanceTrend => 'Attendance Trend';

  @override
  String get adminDashAcademicGradeTrend => 'Academic Grade Trend';

  @override
  String get adminDashScoreLabel => 'Score';

  @override
  String get adminDashSubjectPerformance => 'Subject Performance';

  @override
  String get adminDashSectionComparison => 'Section Comparison';

  @override
  String get adminDashAttendancePercentLegend => 'Attendance %';

  @override
  String get adminDashAvgResultPercentLegend => 'Avg Result %';

  @override
  String get adminDashFacultySpotlight => 'Faculty Spotlight';

  @override
  String get adminDashHighPerformers => 'High Performers';

  @override
  String get adminDashAttendanceAlerts => 'Attendance Alerts';

  @override
  String get adminDashTotalTeachers => 'Total Teachers';

  @override
  String get adminDashAvgResults => 'Avg. Results';

  @override
  String get adminUsersTitle => 'User Management';

  @override
  String get adminUsersImportTooltip => 'Import via CSV/Excel';

  @override
  String adminUsersTabClasses(int count) {
    return 'Classes ($count)';
  }

  @override
  String adminUsersTabStudents(int count) {
    return 'Students ($count)';
  }

  @override
  String adminUsersTabTeachers(int count) {
    return 'Teachers ($count)';
  }

  @override
  String get adminUsersSearchStudentsHint => 'Search by name or roll number...';

  @override
  String get adminUsersSearchTeachersHint => 'Search by name or subjects...';

  @override
  String get adminUsersAddClassTitle => 'Add New Class';

  @override
  String get adminUsersGradeHint => 'Std (e.g. 10)';

  @override
  String get adminUsersSectionHint => 'Section (optional, e.g. A)';

  @override
  String get adminUsersAdd => 'Add';

  @override
  String adminUsersClassAdded(String cls) {
    return 'Class $cls added.';
  }

  @override
  String get adminUsersAddClassFailed => 'Failed to add class.';

  @override
  String get adminUsersDeleteClassTitle => 'Delete Class';

  @override
  String adminUsersDeleteStudentsWarning(int count) {
    return 'Permanently deletes $count student(s) and their login access.';
  }

  @override
  String adminUsersUnassignTeachersWarning(int count) {
    return 'Unassigns $count teacher(s) from this class (their accounts are kept).';
  }

  @override
  String adminUsersDeleteClassPrompt(String cls) {
    return 'Delete Class $cls?';
  }

  @override
  String get adminUsersCannotBeUndone => 'This cannot be undone.';

  @override
  String adminUsersClassDeleted(String cls) {
    return 'Class $cls deleted.';
  }

  @override
  String get adminUsersDeleteClassFailed => 'Failed to delete class.';

  @override
  String get adminUsersImportComplete => 'Import complete.';

  @override
  String get adminUsersImportFailed =>
      'Failed to import file. Please check the format and try again.';

  @override
  String get adminUsersConfirmDeleteTitle => 'Confirm Delete';

  @override
  String adminUsersConfirmDeleteBody(String name) {
    return 'Delete $name? This cannot be undone and removes their login access.';
  }

  @override
  String get adminUsersThisStudent => 'this student';

  @override
  String get adminUsersThisTeacher => 'this teacher';

  @override
  String get adminUsersTeacherDeleted => 'Teacher deleted.';

  @override
  String get adminUsersDeleteTeacherFailed => 'Failed to delete teacher.';

  @override
  String get adminUsersUpdateCredentialsFailed =>
      'Failed to update credentials.';

  @override
  String get adminUsersStudentAdded => 'Student added.';

  @override
  String get adminUsersSomethingWentWrong => 'Something went wrong.';

  @override
  String get adminUsersAddTeacherFailed => 'Failed to add teacher.';

  @override
  String get adminUsersUpdateTeacherFailed => 'Failed to update teacher.';

  @override
  String get adminUsersTeacherAdded => 'Teacher added.';

  @override
  String get adminUsersTeacherUpdated => 'Teacher updated.';

  @override
  String get adminUsersNoClassesYet =>
      'No classes yet. Tap \"Add Class\" to create one.';

  @override
  String get adminUsersNoStudentsFound => 'No students found.';

  @override
  String get adminUsersNoTeachersFound => 'No teachers found.';

  @override
  String adminUsersStudentsCountSuffix(int count) {
    return '$count Student(s)';
  }

  @override
  String adminUsersTeachersCountSuffix(int count) {
    return '$count Teacher(s)';
  }

  @override
  String get adminUsersFacultyFallback => 'Faculty';

  @override
  String get adminUsersAddClass => 'Add Class';

  @override
  String get adminUsersAddTeacher => 'Add Teacher';

  @override
  String get adminUsersFirstLastRequired => 'First and last name are required.';

  @override
  String get adminUsersEmailRequired => 'Email address is required.';

  @override
  String get adminUsersSelectAddClassFirst =>
      'Please select or add a class first.';

  @override
  String get adminUsersEnrolledSubjectsMentors => 'Enrolled Subjects & Mentors';

  @override
  String adminUsersNoMentorAssigned(String subject) {
    return 'No teacher is assigned to $subject in this class yet.';
  }

  @override
  String get adminUsersAssignTeacherHint => 'Assign teacher';

  @override
  String get adminUsersNewPasswordHint =>
      'New password (leave blank to keep current)';

  @override
  String get adminUsersEditTeacher => 'Edit Teacher';

  @override
  String get adminUsersPasswordRequiredNewTeacher =>
      'Password is required for new teachers.';

  @override
  String get adminUsersAssignClassRequired =>
      'Assign at least one lecturing class to this teacher.';

  @override
  String get adminUsersDepartmentSubjects => 'Subjects (optional)';

  @override
  String get adminUsersNoSubjectsHint =>
      'No subjects yet — add one via a class-subject pairing below once teachers exist.';

  @override
  String get adminUsersLecturingClasses => 'Lecturing Classes / Std (optional)';

  @override
  String get adminUsersNoClassesHint =>
      'No classes created yet — add one in the Classes tab first.';

  @override
  String get adminUsersQualificationsLabel =>
      'Qualifications (comma separated, optional)';

  @override
  String get adminUsersSubjectsTaughtPerClass => 'Subjects Taught Per Class';

  @override
  String get adminUsersPickSubjectsFirst => 'Pick subjects above first.';

  @override
  String get adminUsersDepartmentLabel => 'Department';

  @override
  String get adminUsersPasswordLabel => 'Password';

  @override
  String get adminLeaveTitle => 'Leave Approvals';

  @override
  String get adminLeaveFilterApproved => 'Approved';

  @override
  String get adminLeaveFilterRejected => 'Rejected';

  @override
  String adminLeaveNoRequestsFound(String filter) {
    return 'No $filter leave requests found.';
  }

  @override
  String get adminAnnouncementsTitle => 'Announcements';

  @override
  String get adminAnnouncementsTitleRequired =>
      'Title and message are required.';

  @override
  String get adminAnnouncementsSent => 'Announcement sent.';

  @override
  String get adminAnnouncementsSendFailed => 'Failed to send announcement.';

  @override
  String get adminAnnouncementsNewHeader => 'New Announcement';

  @override
  String get adminAnnouncementsTitleLabel => 'Title';

  @override
  String get adminAnnouncementsMessageLabel => 'Message';

  @override
  String get adminAnnouncementsSendToHint =>
      'Send to (leave empty for everyone)';

  @override
  String get adminAnnouncementsTeachers => 'Teachers';

  @override
  String get adminAnnouncementsStudents => 'Students';

  @override
  String get adminAnnouncementsLimitGradesHint => 'Limit to grades (optional)';

  @override
  String get adminAnnouncementsNoClassesYet => 'No classes created yet.';

  @override
  String adminAnnouncementsGradeChip(String g) {
    return 'Grade $g';
  }

  @override
  String get adminAnnouncementsSending => 'Sending...';

  @override
  String get adminAnnouncementsSendButton => 'Send Announcement';

  @override
  String get adminAnnouncementsSentHeader => 'Sent Announcements';

  @override
  String get adminAnnouncementsNoneSentYet => 'No announcements sent yet.';

  @override
  String get adminAnnouncementsEveryone => 'Everyone';

  @override
  String adminAnnouncementsGradesScope(String list) {
    return 'Grades $list';
  }

  @override
  String get adminChatLogsTitle => 'Chat Log Audit';

  @override
  String get adminChatLogsSearchHint =>
      'Search by sender, recipient, or content...';

  @override
  String get adminChatLogsNoMessagesFound => 'No messages found.';

  @override
  String get adminChatLogsDeletedBySender => '(message deleted by sender)';

  @override
  String get adminSmsLogsTitle => 'SMS Log Audit';

  @override
  String get adminSmsLogsSearchHint => 'Search by recipient or content...';

  @override
  String get adminSmsLogsNoRecordsFound => 'No SMS records found.';

  @override
  String get adminSmsLogsUnknownRecipient => 'Unknown recipient';

  @override
  String adminSmsLogsSentBy(String sender, String time) {
    return 'Sent by $sender • $time';
  }

  @override
  String get adminSmsLogsSystemFallback => 'System';

  @override
  String get adminSmsLogsStatusSent => 'SENT';

  @override
  String get adminSmsLogsStatusDelivered => 'DELIVERED';

  @override
  String get adminSmsLogsStatusFailed => 'FAILED';

  @override
  String get adminSmsLogsStatusPending => 'PENDING';

  @override
  String get adminReportsTitle => 'Reports';

  @override
  String get adminReportsNoClassesYet => 'No classes yet.';

  @override
  String get adminReportsTestScoreRecords => 'Test Score Records';

  @override
  String get adminReportsSearchHint => 'Search by student, test, or subject...';

  @override
  String get adminReportsNoTestScoresFound => 'No test scores found.';

  @override
  String adminReportsShowingOf(int count) {
    return 'Showing 50 of $count records. Refine your search to see more.';
  }

  @override
  String get superAdminDashRevenueOverview => 'REVENUE OVERVIEW';

  @override
  String superAdminDashRevenueCollectedTitle(String amount) {
    return '$amount collected across the platform';
  }

  @override
  String get superAdminDashViewPaymentsHistory => 'View Payments History';

  @override
  String get superAdminDashTotalAdmins => 'Total Admins';

  @override
  String get superAdminDashRevenueCollectedLabel => 'Revenue Collected';

  @override
  String get superAdminDashQuickActions => 'Quick Actions';

  @override
  String get superAdminDashManageAdmins => 'Manage Administrators';

  @override
  String get superAdminDashManageAdminsDesc =>
      'Create, search, or edit system admin accounts';

  @override
  String get superAdminDashViewPaymentsLedger => 'View Payments Ledger';

  @override
  String get superAdminDashViewPaymentsLedgerDesc =>
      'Track tuition fees and invoice states';

  @override
  String get superAdminDashRecentPayments => 'Recent Payments';

  @override
  String get superAdminDashNoPaymentRecords => 'No payment records yet.';

  @override
  String get superAdminDashUnknownStudent => 'Unknown';

  @override
  String get superAdminDashStatusPaid => 'PAID';

  @override
  String get superAdminDashStatusFailed => 'FAILED';

  @override
  String get superAdminDashStatusPending => 'PENDING';

  @override
  String get superAdminAdminsTitle => 'Administrators';

  @override
  String get superAdminAdminsNoneFound => 'No administrators found.';

  @override
  String get superAdminAdminsActive => 'Active';

  @override
  String get superAdminAdminsPaused => 'Paused';

  @override
  String get superAdminPaymentsTitle => 'Payments History';

  @override
  String get superAdminPaymentsNoneFound => 'No payment records found.';

  @override
  String get chatListStartNewChat => 'Start a New Chat';

  @override
  String get chatListSearchContacts => 'Search contacts...';

  @override
  String get chatListNoMatchingContacts => 'No matching contacts found.';

  @override
  String get chatListMessagesTitle => 'Messages';

  @override
  String get chatListNoActiveConversations => 'No active conversations found.';

  @override
  String get chatListTapNewChatHint =>
      'Tap \"New Chat\" to connect with others.';

  @override
  String get chatListNewChat => 'New Chat';

  @override
  String get chatMessageDeletedByDefault => 'This message was deleted';

  @override
  String get chatNoAppToOpen => 'No app found to open this file.';

  @override
  String get chatFailedOpenAttachment => 'Failed to open attachment.';

  @override
  String get chatDeleteMessageTitle => 'Delete Message';

  @override
  String get chatDeleteMessageConfirm =>
      'Delete this message? This cannot be undone.';

  @override
  String get chatNotConnectedReconnecting => 'Not connected — reconnecting...';

  @override
  String get chatFailedDeleteMessage => 'Failed to delete message.';

  @override
  String get chatFailedSendMessage => 'Failed to send message.';

  @override
  String get chatVideoTapToPlay => 'Video · Tap to play';

  @override
  String get chatDocumentTapToOpen => 'Document · Tap to open';

  @override
  String get chatAudioTapToPlay => 'Audio · Tap to play';

  @override
  String chatSayHello(String name) {
    return 'Say hello to $name!';
  }

  @override
  String get chatTypeMessage => 'Type a message...';

  @override
  String get chatAudio => 'Audio';

  @override
  String get underDevelopmentMessage =>
      'This section is under development. Detailed performance reports will be available here soon.';

  @override
  String pointsCardPtsValue(int count) {
    return '$count pts';
  }

  @override
  String pointsCardAttendanceLabel(int streak) {
    return 'Attendance Points • $streak/15d streak';
  }

  @override
  String pointsCardTestLabel(int count) {
    return 'Test Points • $count tests';
  }

  @override
  String get pointsCardBreakdownTitle => 'Points Breakdown';

  @override
  String pointsCardTotalPts(int count) {
    return '$count total pts';
  }

  @override
  String get pointsCardAttendancePointsSection => 'Attendance Points';

  @override
  String get pointsCardDaysAttended => 'Days attended';

  @override
  String get pointsCardDailyPoints => 'Daily points (5/day)';

  @override
  String get pointsCard15DayStreakBonuses => '15-day streak bonuses';

  @override
  String get pointsCardBonusPoints => 'Bonus points (25/streak)';

  @override
  String get pointsCardCurrentStreak => 'Current streak';

  @override
  String pointsCardStreakOf15(int count) {
    return '$count / 15 days';
  }

  @override
  String get pointsCardTestPointsSection => 'Test Points';

  @override
  String get pointsCardNoTestsYet => 'No tests recorded yet.';

  @override
  String pointsCardTestRowLabel(String title, String subject) {
    return '$title ($subject)';
  }

  @override
  String pointsCardTestRowValue(String pct, String pts) {
    return '$pct% → $pts pts';
  }

  @override
  String get accountSwitchFailed => 'Failed to switch account profile.';

  @override
  String get accountSwitchTitle => 'Switch Profile';

  @override
  String get accountSwitchNoOtherProfiles =>
      'No other profiles found. You can add an existing account to switch between profiles.';

  @override
  String get accountSwitchAddExisting => 'Add Existing Account';

  @override
  String get reportWidgetsDefaultAttentionMessage =>
      'Attendance rate is below 75%. Please contact the class teacher to review attendance concerns.';

  @override
  String get reportWidgetsAttentionRequired => 'Attention Required';

  @override
  String get reportWidgetsTotalLabel => 'Total';

  @override
  String get reportWidgetsAttendancePatternTitle => 'Attendance Pattern';

  @override
  String get reportWidgetsPeriodLabel => 'Period';

  @override
  String get reportWidgetsAllSubjects => 'All Subjects';

  @override
  String get reportWidgetsHighestScore => 'Highest Score';

  @override
  String get reportWidgetsPassRate => 'Pass Rate';

  @override
  String reportWidgetsNoTestResultsPeriod(String subjectSuffix) {
    return 'No test results recorded for this period$subjectSuffix.';
  }

  @override
  String reportWidgetsInSubjectSuffix(String subject) {
    return ' in $subject';
  }

  @override
  String get authNoAccount => 'No account?';

  @override
  String get authSignUpLink => 'Sign up';

  @override
  String get applyTitle => 'Apply for access';

  @override
  String get applySubtitle =>
      'Register your school or institute. We will review and approve it.';

  @override
  String get applyOrgName => 'Organization name';

  @override
  String get applyOwnerName => 'Owner / applicant name';

  @override
  String get applyPhone => 'Phone number';

  @override
  String get applyEmail => 'Email';

  @override
  String get applyWebsiteOptional => 'Website (optional)';

  @override
  String get applyAddress => 'Address';

  @override
  String get applyCity => 'City';

  @override
  String get applyState => 'State';

  @override
  String get applyPassword => 'Password';

  @override
  String get applyConfirmPassword => 'Confirm password';

  @override
  String get applyRequired => 'This field is required';

  @override
  String get applyEmailInvalid => 'Enter a valid email address';

  @override
  String get applyPasswordShort => 'Password must be at least 8 characters';

  @override
  String get applyPasswordMismatch => 'Passwords do not match';

  @override
  String applyAgree(String policy) {
    return 'I confirm the details are correct and agree to the $policy.';
  }

  @override
  String get applyAgreeRequired => 'Please accept to continue';

  @override
  String get applySubmit => 'Submit application';

  @override
  String get applyFailed =>
      'Could not submit your application. Please try again.';

  @override
  String get applySuccessTitle => 'Application submitted';

  @override
  String applySuccessBody(String email) {
    return 'Your application was successful. Our team will review it and get back to you at $email once it is approved.';
  }

  @override
  String applyReference(String ref) {
    return 'Reference: $ref';
  }

  @override
  String get applySuccessHint =>
      'After approval, sign in with the email and password you just set. Until then, signing in shows your application status.';

  @override
  String get applyBackToSignIn => 'Back to sign in';

  @override
  String get applyHaveAccount => 'Already have an account?';

  @override
  String get navApplications => 'Applications';

  @override
  String get applicationsTitle => 'Applications';

  @override
  String get applicationsPending => 'Pending';

  @override
  String get applicationsApproved => 'Approved';

  @override
  String get applicationsDeclined => 'Declined';

  @override
  String get applicationsSearchHint => 'Search name, owner, email, city';

  @override
  String get applicationsEmpty => 'No applications here.';

  @override
  String get applicationsLoadFailed => 'Could not load applications.';

  @override
  String get applicationsActionFailed =>
      'Something went wrong. Please try again.';

  @override
  String get applicationsApprove => 'Approve';

  @override
  String get applicationsApproveAnyway => 'Approve anyway';

  @override
  String get applicationsDecline => 'Decline';

  @override
  String get applicationsConfirmDecline => 'Confirm decline';

  @override
  String get applicationsDeclineReason =>
      'Reason for declining (the applicant will see this)';

  @override
  String get applicationsReasonRequired => 'Please give a reason.';

  @override
  String applicationsApproveConfirm(String name) {
    return 'Approve \"$name\"? They will be able to sign in right away.';
  }

  @override
  String applicationsApplied(String date) {
    return 'Applied $date';
  }

  @override
  String get applicationsOwner => 'Owner';

  @override
  String get applicationsWebsite => 'Website';

  @override
  String get applicationsCityState => 'City / State';

  @override
  String get applicationsReference => 'Reference';

  @override
  String get applicationsDeclineReasonLabel => 'Decline reason';

  @override
  String get settingsMenuDeleteAccountTitle => 'Delete Account';

  @override
  String get settingsMenuDeleteAccountSubtitle =>
      'Permanently delete your account and data';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This permanently deletes your account and your personal records (attendance, results, messages and notifications). Content you created for the school, such as homework and announcements, stays with the school. This cannot be undone.';

  @override
  String deleteOrgBody(String org) {
    return 'You are the only admin of $org. Deleting your account will permanently delete the whole organization: every teacher and student account, attendance, results, homework, announcements, chats and uploaded files. This cannot be undone.';
  }

  @override
  String get deleteOrgTypeName => 'Type the organization name to confirm';

  @override
  String get deleteAccountPassword => 'Enter your password';

  @override
  String get deleteAccountButton => 'Delete my account';

  @override
  String get deleteOrgButton => 'Delete organization';

  @override
  String get deleteAccountPasswordRequired =>
      'Please enter your password to confirm.';

  @override
  String get deleteAccountFailed =>
      'Could not delete the account. Please try again.';

  @override
  String get applicationsAppliedOn => 'Applied';

  @override
  String get applyPrivacyPolicyLink => 'Privacy Policy';

  @override
  String get privacyPolicyClose => 'Close';

  @override
  String get privacyPolicyOpenFull => 'Open full page';

  @override
  String get commonClose => 'Close';

  @override
  String get adminImportButton => 'Bulk import';

  @override
  String get adminImportTemplate => 'Download template';

  @override
  String get adminImportTemplateFailed => 'Could not download the template.';

  @override
  String adminImportProgress(int done, int total) {
    return 'Importing… $done of $total';
  }

  @override
  String get adminImportFinished => 'Import finished';

  @override
  String adminImportSummary(int imported, int failed) {
    return '$imported imported, $failed skipped';
  }

  @override
  String adminImportRowError(int row, String name, String message) {
    return 'Row $row ($name): $message';
  }

  @override
  String get adminImportNoErrors => 'All rows were imported.';

  @override
  String get adminImportHint => 'Use the template so the columns match.';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsScopeOverall => 'Overall';

  @override
  String get statsScopeClass => 'Class';

  @override
  String get statsScopeSubject => 'Subject';

  @override
  String get statsClassLabel => 'Class';

  @override
  String get statsSubjectLabel => 'Subject';

  @override
  String get statsAllClasses => 'All classes';

  @override
  String get statsPeriodWeek => 'This Week';

  @override
  String get statsPeriodLastWeek => 'Last Week';

  @override
  String get statsPeriodMonth => 'This Month';

  @override
  String get statsPeriodLastMonth => 'Last Month';

  @override
  String get statsPeriodQuarter => 'Quarter';

  @override
  String get statsPeriodCustom => 'Custom';

  @override
  String get statsChartOverTime => 'Attendance & Marks Over Time';

  @override
  String get statsMarks => 'Marks';

  @override
  String get statsFrom => 'From';

  @override
  String get statsTo => 'To';

  @override
  String get statsPickDate => 'Pick a date';

  @override
  String statsRange(String from, String to) {
    return '$from to $to';
  }

  @override
  String get statsStudents => 'Students';

  @override
  String get statsAttendanceRate => 'Attendance rate';

  @override
  String get statsPresent => 'Present';

  @override
  String get statsAbsent => 'Absent';

  @override
  String get statsLate => 'Late';

  @override
  String get statsRecords => 'Attendance records';

  @override
  String get statsAvgScore => 'Average score';

  @override
  String get statsPassRate => 'Pass rate';

  @override
  String get statsTests => 'Tests held';

  @override
  String get statsResults => 'Results recorded';

  @override
  String get statsHighest => 'Highest score';

  @override
  String get statsLowest => 'Lowest score';

  @override
  String get statsPassed => 'Passed';

  @override
  String get statsFailed => 'Failed';

  @override
  String statsBelowThreshold(int threshold) {
    return 'Students below $threshold% attendance';
  }

  @override
  String get statsSectionAttendance => 'Attendance';

  @override
  String get statsSectionPerformance => 'Performance';

  @override
  String get statsGradeDistribution => 'Grade distribution';

  @override
  String get statsByClass => 'By class';

  @override
  String get statsBySubject => 'By subject';

  @override
  String get statsTimeline => 'Timeline';

  @override
  String get statsLowAttendance => 'Low attendance students';

  @override
  String get statsTopPerformers => 'Top performers';

  @override
  String get statsNeedsAttention => 'Needs attention';

  @override
  String get statsColClass => 'Class';

  @override
  String get statsColSubject => 'Subject';

  @override
  String get statsColStudents => 'Students';

  @override
  String get statsColAttendance => 'Attend.';

  @override
  String get statsColAvg => 'Avg';

  @override
  String get statsColPass => 'Pass';

  @override
  String get statsColResults => 'Results';

  @override
  String get statsColPeriod => 'Period';

  @override
  String get statsNoData => 'No data for this selection.';

  @override
  String get statsLoadFailed => 'Could not load statistics.';

  @override
  String statsAbsentCount(int n) {
    return '$n absent';
  }

  @override
  String statsPassMarkNote(int mark) {
    return 'Pass mark is $mark%.';
  }

  @override
  String get superAdminDashManageOrgs => 'Manage Organisations';

  @override
  String get superAdminDashManageOrgsDesc =>
      'See each organisation with its students, teachers and admins';

  @override
  String get orgsTitle => 'Organisations';

  @override
  String get orgsSearchHint => 'Search organisations';

  @override
  String get orgsEmpty => 'No organisations found.';

  @override
  String get orgsLoadFailed => 'Could not load organisations.';

  @override
  String get orgStudents => 'Students';

  @override
  String get orgTeachers => 'Teachers';

  @override
  String get orgClasses => 'Classes';

  @override
  String get orgAdmins => 'Admins';

  @override
  String get orgDetailsTitle => 'Organisation details';

  @override
  String get orgAdminsHeading => 'Administrators';

  @override
  String get orgPlan => 'Plan';

  @override
  String get orgCreated => 'Created';

  @override
  String get orgInactive => 'Inactive';

  @override
  String get orgNoAdmins => 'No administrators.';

  @override
  String get settingsMenuComplaintsTitle => 'Teacher Remarks & Complaints';

  @override
  String get settingsMenuComplaintsSubtitle =>
      'View behavior, homework & academic remarks';

  @override
  String get studentComplaintsEmptyTitle => 'No Remarks or Complaints';

  @override
  String get studentComplaintsEmptySubtitle =>
      'Keep up the excellent conduct and consistency in your studies!';

  @override
  String get studentComplaintsDateLabel => 'Date';

  @override
  String get studentComplaintsTeacherLabel => 'Teacher';

  @override
  String get studentComplaintsSubjectLabel => 'Subject';

  @override
  String get studentComplaintsCategoryLabel => 'Category';

  @override
  String get studentComplaintsCustomNote => 'Teacher\'s Note';

  @override
  String get studentComplaintsClear => 'Clear All';

  @override
  String get studentComplaintsSave => 'Save Complaints';

  @override
  String get settingsEmailLabel => 'Email';

  @override
  String get settingsEmailInvalid => 'Please enter a valid email address.';

  @override
  String get settingsPhoneOptionalHint => 'Phone Number (optional)';

  @override
  String get settingsPhoneInvalid => 'Please enter a valid phone number.';

  @override
  String get settingsPasswordSecurityHeader => 'Password & Security';

  @override
  String get settingsCurrentPassword => 'Current Password';

  @override
  String get settingsCurrentPasswordRequired =>
      'Current password is required to change email, phone, or password.';

  @override
  String get settingsNewPassword => 'New Password (optional)';

  @override
  String get settingsConfirmNewPassword => 'Confirm New Password';

  @override
  String get settingsPasswordTooShort =>
      'Password must be at least 8 characters.';

  @override
  String get settingsPasswordsDoNotMatch => 'New passwords do not match.';

  @override
  String get settingsShowPassword => 'Show password';

  @override
  String get settingsHidePassword => 'Hide password';

  @override
  String get notificationJustNow => 'Now';

  @override
  String get notificationMessageHeader => 'Message';

  @override
  String get notificationNoAdditionalText => 'No additional message text.';

  @override
  String get notificationBackToNotifications => 'Back to Notifications';

  @override
  String get notificationTypeAttendance => 'Attendance';

  @override
  String get notificationTypeHomework => 'Homework';

  @override
  String get notificationTypeLeave => 'Leave Update';

  @override
  String get notificationTypeResult => 'Exam Result';

  @override
  String get notificationTypeTest => 'Class Test';

  @override
  String get notificationTypeChat => 'Message';

  @override
  String get notificationTypeSchedule => 'Timetable';

  @override
  String get notificationTypeAnnouncement => 'Announcement';

  @override
  String get notificationTypeStudyMaterial => 'Study Material';

  @override
  String get notificationTypeGeneral => 'General Alert';

  @override
  String get notificationsTriggeringTest => 'Triggering test notification...';

  @override
  String get notificationsSendTestTooltip => 'Send Test Notification';

  @override
  String get notificationsOffBanner =>
      'Notifications are off. Tap to enable phone alerts.';

  @override
  String get notificationsEnableButton => 'Enable';

  @override
  String get greetingMorning => 'Good Morning';

  @override
  String get greetingAfternoon => 'Good Afternoon';

  @override
  String get greetingEvening => 'Good Evening';

  @override
  String get commonTryAgain => 'Try Again';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonNoDataAvailable => 'No data available';

  @override
  String get commonNoDataYet => 'No data yet';

  @override
  String get commonNetworkError => 'Network error. Please try again.';

  @override
  String get commonUnknown => 'Unknown';

  @override
  String get commonTeacherFallback => 'Teacher';

  @override
  String get commonGeneralSubject => 'General';

  @override
  String get commonUserFallback => 'User';

  @override
  String get launchPoweredBy => 'Powered by Avyam Edu';

  @override
  String get studentDashAbsentTodayTitle => 'Absent Today';

  @override
  String get studentDashAbsentTodaySubtitle =>
      'You have been marked absent today. Tap to view full details.';

  @override
  String get studentDashTapForDetails => 'Tap to view details';

  @override
  String get studentDashSubjectMastery => 'Subject Mastery';

  @override
  String get studentDashTestDistribution => 'Test Distribution';

  @override
  String get studentDashAttendanceShort => 'Attd.';

  @override
  String get studentDashTeacherRemarksTitle => 'Teacher Remarks';

  @override
  String studentDashPointsSuffix(int points) {
    return '$points pts';
  }

  @override
  String get absenceDetailsTitle => 'Absence Details';

  @override
  String get absenceDetailsSubtitle =>
      'Complete history of your absent records';

  @override
  String get absenceDetailsEmpty =>
      'No absences recorded! Keep up the great attendance.';

  @override
  String get absenceDetailsLoadError => 'Could not load absence details.';

  @override
  String get absenceDetailsDateTime => 'Date & Time';

  @override
  String get absenceDetailsSubject => 'Subject';

  @override
  String get absenceDetailsClass => 'Class';

  @override
  String get absenceDetailsTeacher => 'Assigned Teacher';

  @override
  String absenceDetailsTotalCount(int count) {
    return '$count Absence(s)';
  }

  @override
  String get forceUpdateTitle => 'Update Required';

  @override
  String get forceUpdateBody =>
      'A newer version of the app is available. Please update to continue using Avyam Edu.';

  @override
  String forceUpdateVersion(String version) {
    return 'Current version: $version';
  }

  @override
  String get forceUpdateButton => 'Update on Play Store';

  @override
  String get appUpdateAvailableTitle => 'Update Available';

  @override
  String appUpdateBody(String versionSuffix) {
    return 'A new update of Avyam Edu is available on the Google Play Store.$versionSuffix';
  }

  @override
  String get appUpdateSubtitle =>
      'Please update to get the latest features, performance improvements, and bug fixes.';

  @override
  String get appUpdateLater => 'Later';

  @override
  String get appUpdateNow => 'Update';

  @override
  String get settingsOrgTitle => 'Organization Settings';

  @override
  String get settingsOrgSubtitle =>
      'Add or edit your organization photo/logo and display name';

  @override
  String get settingsOrgLogoTitle => 'Organization Photo / Logo';

  @override
  String get settingsOrgLogoHint =>
      'PNG, JPG, WEBP or GIF up to 2 MB. Shown across the website and mobile app.';

  @override
  String get settingsOrgLogoTooLarge => 'Logo image must be 2 MB or smaller.';

  @override
  String get settingsOrgLogoUpdated =>
      'Organization logo updated successfully!';

  @override
  String get settingsOrgLogoRemoved => 'Organization logo removed.';

  @override
  String get settingsOrgLogoUploadBtn => 'Upload Logo';

  @override
  String get settingsOrgLogoChangeBtn => 'Change Logo';

  @override
  String get settingsOrgLogoUploading => 'Uploading...';

  @override
  String get settingsOrgLogoRemoveBtn => 'Remove';

  @override
  String get settingsOrgNameTitle => 'Organization Display Name';

  @override
  String get settingsOrgNameHint => 'Enter your school or organization name';

  @override
  String get settingsOrgNameEmpty => 'Organization name cannot be empty.';

  @override
  String get settingsOrgNameUpdated =>
      'Organization name updated successfully!';

  @override
  String get settingsOrgSaveChanges => 'Save Changes';

  @override
  String settingsComplaintsTotal(int count) {
    return 'Total Remarks: $count';
  }

  @override
  String get settingsComplaintsSubtitle =>
      'Review the feedback provided by your teachers below.';

  @override
  String get settingsComplaintsLoadFailed => 'Failed to load remarks';

  @override
  String get settingsComplaintsConnectError => 'Error connecting to server';

  @override
  String get settingsComplaintsDefaultLine => 'Remark recorded by teacher.';

  @override
  String get accountSwitchLinkedRoles => 'LINKED ROLES (1-TAP SWITCH)';

  @override
  String get accountSwitchSavedAccounts => 'SAVED ACCOUNTS';

  @override
  String get loginChooseRoleTitle => 'Choose Account Role';

  @override
  String get loginSelectStudentTitle => 'Select Student Profile';

  @override
  String get loginMultiRoleSubtitle =>
      'Multiple roles are linked to these credentials. Select how you want to continue:';

  @override
  String get loginMultiStudentSubtitle =>
      'Multiple students are registered under this mobile number. Select a profile to continue:';

  @override
  String get pieChartTotalTests => 'TESTS';

  @override
  String pieChartTestsCount(int count) {
    return '$count tests';
  }

  @override
  String pieChartSummary(int total, int subjects) {
    return 'Total: $total tests across $subjects subjects';
  }

  @override
  String areaChartTarget(int pct) {
    return 'Target ($pct%)';
  }

  @override
  String get radarNoSubjectData => 'No subject data available';

  @override
  String get reportPresetWeek => 'Last Week';

  @override
  String get reportPresetMonth => 'Last Month';

  @override
  String get reportPreset3Months => 'Last 3 Months';

  @override
  String get reportPresetJoining => 'Since Joining';

  @override
  String get reportPresetCustom => 'Custom Range';

  @override
  String get addOrgTitle => 'Add Organisation';

  @override
  String get addOrgNameLabel => 'Organisation Name *';

  @override
  String get addOrgNameMinError => 'Enter at least 2 characters';

  @override
  String get addOrgPlanLabel => 'Plan';

  @override
  String get addOrgPlanStandard => 'Standard';

  @override
  String get addOrgPlanFree => 'Free';

  @override
  String get addOrgPlanEnterprise => 'Enterprise';

  @override
  String get addOrgOwnerLabel => 'Owner / Admin Name';

  @override
  String get addOrgAdminEmailLabel => 'Admin Email *';

  @override
  String get addOrgAdminPasswordLabel => 'Admin Password * (min 8 chars)';

  @override
  String get addOrgGeneratePassword => 'Generate password';

  @override
  String get addOrgCreateButton => 'Create Organisation';

  @override
  String get editOrgTitle => 'Edit Organization';

  @override
  String get editOrgDiscardTitle => 'Discard changes?';

  @override
  String get editOrgDiscardBody =>
      'You have unsaved edits to this organization. Leaving now will discard them.';

  @override
  String get editOrgKeepEditing => 'Keep editing';

  @override
  String get editOrgDiscard => 'Discard';

  @override
  String get editOrgReset => 'Reset';

  @override
  String get editOrgProfileSection => 'Organization Profile';

  @override
  String get editOrgProfileSubtitle => 'Core identity and subscription tier';

  @override
  String get editOrgOwnerSection => 'Owner & Contact';

  @override
  String get editOrgOwnerSubtitle =>
      'Primary point of contact and billing details';

  @override
  String get editOrgLocationSection => 'Location';

  @override
  String get editOrgLocationSubtitle => 'Campus street address and region';

  @override
  String get editOrgAdminSection => 'Admin Access & Security';

  @override
  String get editOrgAdminSubtitle =>
      'Reset the organization admin login password';

  @override
  String get editOrgGenerateStrongPassword => 'Generate strong password';

  @override
  String get editOrgCopyPassword => 'Copy password';

  @override
  String get editOrgPasswordCopied => 'Admin password copied to clipboard';

  @override
  String get editOrgUpdated => 'Organization updated';

  @override
  String get editOrgAndPasswordUpdated =>
      'Organization & admin password updated';

  @override
  String get editOrgNameRequired => 'Organization name is required';

  @override
  String get editOrgNameHint => 'e.g. Sunrise Public School';

  @override
  String get editOrgWebsiteLabel => 'Website URL';

  @override
  String get editOrgOwnerNameLabel => 'Owner Name';

  @override
  String get editOrgOwnerPhoneLabel => 'Owner Phone';

  @override
  String get editOrgContactEmailLabel => 'Contact Email';

  @override
  String get editOrgContactPhoneLabel => 'Contact Phone';

  @override
  String get editOrgStreetAddressLabel => 'Street Address';

  @override
  String get editOrgStreetAddressHint => 'Building, street, landmark';

  @override
  String get editOrgAdminAccountLabel => 'Admin Account';

  @override
  String get editOrgNewAdminPasswordLabel => 'New Admin Password';

  @override
  String get editOrgPasswordHelper =>
      'Leave blank to keep the current password unchanged.';

  @override
  String get editOrgSubscriptionPlan => 'Subscription Plan';

  @override
  String get orgsAddOrg => 'Add Org';

  @override
  String get orgsPauseTitle => 'Pause organisation';

  @override
  String get orgsPauseBody =>
      'Admins, teachers and students will be blocked until the pause ends.';

  @override
  String get orgsPauseOneMonth => '1 month';

  @override
  String get orgsPausePickDate => 'Pick an end date';

  @override
  String orgsPauseUntil(String date) {
    return 'Until $date';
  }

  @override
  String get orgsPauseReasonHint => 'Reason (optional)';

  @override
  String get orgsPauseButton => 'Pause';

  @override
  String get orgsResumeButton => 'Resume';

  @override
  String get orgsPausedToast => 'Organisation paused';

  @override
  String get orgsResumedToast => 'Organisation resumed';

  @override
  String get orgsDeletedToast => 'Organisation deleted';

  @override
  String get orgsDeleteTitle => 'Delete organisation';

  @override
  String get orgsDeleteBody =>
      'This permanently deletes the organisation and ALL its data (students, teachers, classes, homework, results, chats…). This cannot be undone.';

  @override
  String orgsDeleteConfirmPrompt(String name) {
    return 'Type \"$name\" to confirm:';
  }

  @override
  String statsSelectedDate(String date) {
    return 'Selected: $date';
  }

  @override
  String get statsNoTestsOnDate => 'No tests on this date';

  @override
  String statsTestsRecordedCount(int count) {
    return '$count test result(s) recorded';
  }

  @override
  String statsAttMarksSummary(String att, String marks) {
    return 'Att: $att% • Marks: $marks%';
  }

  @override
  String get adminUsersImportTargetTitle => 'Target Class for Import';

  @override
  String get adminUsersImportTargetSubtitle =>
      'All students in the spreadsheet will be added to this class, regardless of what class is written in the file.';

  @override
  String get adminUsersExistingClass => 'Existing Class';

  @override
  String get adminUsersCreateNew => '+ Create New';

  @override
  String get adminUsersSelectClass => 'Select Class';

  @override
  String adminUsersClassStudentsCount(String cls, int count) {
    return 'Class $cls ($count students)';
  }

  @override
  String get adminUsersChooseFile => 'Choose File';

  @override
  String get adminUsersAddSubjectTitle => 'Add Subject';

  @override
  String get adminUsersAddSubjectPrompt =>
      'Enter the name of the subject to assign to this teacher:';

  @override
  String get adminUsersSubjectNameLabel => 'Subject Name';

  @override
  String get adminUsersAddAndAssign => 'Add & Assign';

  @override
  String adminUsersStdPrefix(String cls) {
    return 'Std $cls';
  }

  @override
  String get fileLimitExceeded =>
      'File exceeds 2 MB limit. Please select a smaller or compressed document.';

  @override
  String get filesLimitExceeded =>
      'One or more files exceed the 2 MB limit and were skipped.';

  @override
  String get chatFilesLimitExceeded =>
      'One or more files exceed the 2 MB limit and cannot be attached.';

  @override
  String get docOpenFailed => 'Could not open document';

  @override
  String get cameraOpenFailed =>
      'Could not open camera. Please check permissions.';

  @override
  String get teacherTestsUploadQuestionPaper => 'Upload Question Paper';

  @override
  String get teacherTestsUploadAnswerKey => 'Upload Answer Key';

  @override
  String get teacherTestsChooseFromStorage =>
      'Choose PDF, Word doc, or image file from storage';

  @override
  String get teacherTestsTakeCamera => 'Take from Camera Directly';

  @override
  String get teacherTestsCaptureCamera =>
      'Capture document or page photo using camera';

  @override
  String get teacherAttendanceCustomComplaintHint =>
      'Write any custom complaint or remark...';

  @override
  String get downloadShareAction => 'Share';

  @override
  String downloadSavedMessage(String fileName) {
    return 'Downloaded $fileName';
  }

  @override
  String downloadSaveFailed(String fileName) {
    return 'Failed to save $fileName';
  }

  @override
  String downloadSaveDialogTitle(String fileName) {
    return 'Save $fileName';
  }

  @override
  String get authLoginFailed => 'Login failed';

  @override
  String applyRequestFailedStatus(int statusCode) {
    return 'Request failed ($statusCode).';
  }

  @override
  String applyNetworkError(String error) {
    return 'Network error: $error';
  }

  @override
  String get teacherDashSliceHighest => 'Highest';

  @override
  String get teacherDashSliceAverage => 'Average';

  @override
  String get teacherDashSliceLowest => 'Lowest';

  @override
  String get teacherDashSlicePassRate => 'Pass Rate';

  @override
  String get orgsStatusSuspended => 'Suspended';

  @override
  String get orgsStatusPaused => 'Paused';

  @override
  String get orgsPausedUntilLabel => 'Paused until';

  @override
  String get orgsPauseReasonLabel => 'Pause reason';

  @override
  String get commonRequestFailed => 'Request failed';

  @override
  String get adminImportBatchError => 'Batch error';

  @override
  String get adminUsersStdClassLabel => 'Std / Class';

  @override
  String get adminUsersAddSubjectChip => '+ Add Subject';

  @override
  String get leaveStatusPending => 'Pending';

  @override
  String get leaveStatusApproved => 'Approved';

  @override
  String get leaveStatusRejected => 'Rejected';

  @override
  String get leaveTypeFullDay => 'Full Day';

  @override
  String get leaveTypeSingleDay => 'Single Day';

  @override
  String get leaveTypeMultiDay => 'Multi Day';

  @override
  String get leaveTypeHalfDay => 'Half Day';

  @override
  String get leaveTypeMedical => 'Medical';

  @override
  String get leaveTypeGeneral => 'Leave';

  @override
  String reportsDateRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String teacherReportsPercentOfStudents(String pct) {
    return '$pct% of students';
  }

  @override
  String get reportCopiedClipboard =>
      'Report copied — paste into a spreadsheet or notes app.';

  @override
  String teacherStudentsImportFailedStatus(int statusCode) {
    return 'Import failed ($statusCode)';
  }

  @override
  String teacherStudentsImportedPartialError(
      int success, int total, String error) {
    return 'Imported $success/$total. Error: $error';
  }

  @override
  String get adminUsersAssignSubjectsTeachers => 'Assign Subjects & Teachers';

  @override
  String adminUsersAssignSubjectsSubtitle(String cls, int count) {
    return 'Selected subjects will be assigned to all $count student(s) in Class $cls.';
  }

  @override
  String adminUsersSubjectsCountSuffix(int count) {
    return '$count Subject(s)';
  }

  @override
  String get adminUsersSelectSubjects => 'Select Subjects';

  @override
  String get adminUsersAddCustomSubjectHint => 'Add custom subject...';

  @override
  String get adminUsersAssignTeachersToSubjects =>
      'Assign Teachers to Subjects';

  @override
  String get adminUsersNoTeacherOptional => 'No teacher assigned (optional)';

  @override
  String get adminUsersSaveAssignments => 'Save Assignments';

  @override
  String get adminUsersAssignmentsSaved =>
      'Class subjects and teachers updated.';

  @override
  String get adminUsersAssignmentsFailed => 'Failed to save class assignments.';
}
