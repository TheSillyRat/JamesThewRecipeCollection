class AppStrings {
  final String lang;
  const AppStrings(this.lang);

  bool get isVi => lang == 'vi';

  // Navigation
  String get navCatalog => isVi ? 'Công thức' : 'Recipes';
  String get navTips => isVi ? 'Mẹo bếp' : 'Tips';
  String get navAnnouncements => isVi ? 'Vinh danh' : 'Winners';
  String get navContestAdmin => isVi ? 'Quản trị thi' : 'Contests';
  String get navProfile => isVi ? 'Hồ sơ' : 'Profile';

  // Common
  String get retry => isVi ? 'Thử lại' : 'Retry';
  String get cancel => isVi ? 'Hủy' : 'Cancel';
  String get save => isVi ? 'Lưu' : 'Save';
  String get delete => isVi ? 'Xóa' : 'Delete';
  String get edit => isVi ? 'Sửa' : 'Edit';
  String get create => isVi ? 'Tạo mới' : 'Create';
  String get all => isVi ? 'Tất cả' : 'All';
  String get free => 'FREE';
  String get membersOnly => 'MEMBERS ONLY';
  String get roleSwitcher =>
      isVi ? 'Chuyển vai trò thử nghiệm' : 'Switch Demo Role';
  String get guestLabel => isVi ? 'Khách (Guest)' : 'Guest Visitor';
  String get fallbackEn => 'Original in English';
  String get fallbackVi => 'Bản gốc tiếng Việt';

  // Catalog
  String get catalogKicker => isVi
      ? 'KHO CÔNG THỨC · BẾP KHÁCH SẠN 5 SAO'
      : 'CULINARY ARCHIVE · TESTED HOTEL FORMULAS';
  String get catalogTitle => isVi ? 'Danh Mục Công Thức' : 'Recipes Catalog';
  String get searchRecipesHint => isVi
      ? 'Tìm theo tên món hoặc nguyên liệu...'
      : 'Search by dish or ingredient...';
  String get filterFreeOnly => isVi ? 'Miễn phí' : 'Free Only';
  String get filterPremiumOnly => isVi ? 'Thành viên' : 'Members-Only';
  String get guestPaywallBanner => isVi
      ? 'Chế độ Khách: Xem trọn vẹn món FREE. Mở khóa toàn bộ món MEMBERS ONLY chỉ từ \$10/tháng hoặc \$100/năm.'
      : 'Guest Mode: FREE recipes open in full. Unlock all Members-Only dishes for \$10/mo or \$100/yr.';
  String get expiredPaywallBanner => isVi
      ? 'Gói thành viên đã hết hạn. Gia hạn \$10/tháng hoặc \$100/năm để mở khóa lại công thức độc quyền.'
      : 'Your membership has expired. Renew at \$10/mo or \$100/yr to restore Members-Only access.';
  String get unlockMembershipTitle => isVi
      ? 'Mở Khóa Trọn Bộ Công Thức 5 Sao'
      : 'Unlock Every Hotel Recipe & Culinary Tip';
  String get unlockCta => isVi
      ? 'Nâng cấp · \$10/tháng hoặc \$100/năm'
      : 'Unlock · \$10/mo or \$100/yr';
  String get previewIngredients => isVi
      ? 'Xem trước nguyên liệu (2 dòng đầu)'
      : 'Preview Ingredients (First 2 items)';
  String get lockedStepsHint => isVi
      ? 'Các bước thực hiện chi tiết và định lượng còn lại được bảo vệ ở tầng máy chủ cho thành viên còn hạn.'
      : 'Full step-by-step temperatures, timings, and remaining ingredients are server-protected for active members.';
  String get endOfCatalog => isVi
      ? 'Bạn đã xem hết toàn bộ công thức.'
      : 'You have reached the end of the archive.';

  // Cooking Tips
  String get tipsKicker => isVi
      ? 'KỸ THUẬT BẾP & MẸO NẤU ĂN'
      : 'CHEF TECHNIQUES & KITCHEN SHORTCUTS';
  String get tipsTitle => isVi ? 'Mẹo Nấu Ăn' : 'Cooking Tips';
  String get myTipsTab => isVi ? 'Của tôi' : 'My Tips';
  String get newTip => isVi ? 'Đăng mẹo mới' : 'Post New Tip';
  String get editTip => isVi ? 'Chỉnh sửa mẹo bếp' : 'Edit Cooking Tip';
  String get deleteTipTitle => isVi ? 'Xóa mẹo nấu ăn?' : 'Delete Cooking Tip?';
  String get deleteTipConfirm => isVi
      ? 'Hành động này sẽ xóa vĩnh viễn bài viết và toàn bộ bản dịch.'
      : 'This permanently deletes the tip and its translations.';
  String get ownershipBadge => isVi ? 'Bài của bạn' : 'Your Tip';
  String get signInToPostTip => isVi
      ? 'Đăng nhập Thành viên hoặc Admin để đăng và quản lý mẹo bếp.'
      : 'Sign in as Member or Admin to upload, edit, or delete your cooking tips.';

  // Contests & Announcements
  String get contestAdminKicker => isVi
      ? 'CỔNG QUẢN TRỊ · CUỘC THI & CHẤM GIẢI'
      : 'CHEF JAMES ADMIN · CONTESTS & JUDGING';
  String get contestAdminTitle =>
      isVi ? 'Quản Lý Cuộc Thi' : 'Contest Management';
  String get createContest => isVi ? 'Tạo cuộc thi' : 'New Contest';
  String get editContest => isVi ? 'Sửa cuộc thi' : 'Edit Contest';
  String get reviewEntries => isVi ? 'Chấm bài dự thi' : 'Review & Judge';
  String get selectWinnerPublish => isVi
      ? 'Chọn Quán Quân & Công Bố'
      : 'Select Winner & Publish Announcement';
  String get adminOnlyTitle =>
      isVi ? 'Khu vực dành riêng cho Admin' : 'Admin Portal Access Required';
  String get adminOnlyDesc => isVi
      ? 'Chỉ tài khoản Quản trị (Chef James Thew) mới có quyền tạo/xóa cuộc thi, chuyển trạng thái State Machine, chấm điểm và công bố người thắng giải.'
      : 'Only Admin accounts (Chef James Thew) can create/remove contests, manage state transitions, score entries, and publish official winners.';
  String get switchToAdminCta =>
      isVi ? 'Chuyển sang Admin (Chef James)' : 'Switch to Admin (Chef James)';
  String get announcementsKicker => isVi
      ? 'KẾT QUẢ CHÍNH THỨC · CHEF JAMES THEW'
      : 'OFFICIAL RESULTS · SELECTED BY CHEF JAMES THEW';
  String get announcementsTitle =>
      isVi ? 'Thông Báo & Vinh Danh' : 'Contest Announcements';
  String get firstPlaceBadge => isVi
      ? 'GIẢI NHẤT · CÔNG BỐ CHÍNH THỨC'
      : 'FIRST PLACE · WINNER ANNOUNCED';
  String get previousEditions =>
      isVi ? 'Các Mùa Thi Trước' : 'Previous Contest Editions';
  String get liveWinnerSynced => isVi
      ? 'Vừa đồng bộ kết quả quán quân mới nhất!'
      : 'Live sync: New official winner just published!';

  // Profile
  String get profileKicker =>
      isVi ? 'TÀI KHOẢN & GÓI THÀNH VIÊN' : 'ACCOUNT & MEMBERSHIP LEDGER';
  String get profileTitle => isVi ? 'Hồ Sơ Cá Nhân' : 'User Profile';
  String get editProfileInline =>
      isVi ? 'Chỉnh sửa hồ sơ trực tiếp' : 'Edit Profile Inline';
  String get saveProfile =>
      isVi ? 'Lưu thay đổi hồ sơ' : 'Save Profile Changes';
  String get profileSaved => isVi
      ? 'Đã cập nhật hồ sơ và đồng bộ trạng thái toàn ứng dụng.'
      : 'Profile saved and synchronized across the app.';
  String get billingHistory =>
      isVi ? 'Lịch sử hóa đơn' : 'Billing History & Receipts';
  String get guestProfileTitle =>
      isVi ? 'Bạn đang duyệt với tư cách Khách' : 'Browsing as Guest Visitor';
  String get guestProfileDesc => isVi
      ? 'Hãy chuyển sang tài khoản Thành viên hoặc Admin bằng thanh Chuyển vai trò để xem & sửa hồ sơ cá nhân, đăng mẹo bếp hoặc quản trị cuộc thi.'
      : 'Switch to a Member or Admin account via the Demo Role Switcher to view/edit your profile, manage cooking tips, or judge contests.';
}
