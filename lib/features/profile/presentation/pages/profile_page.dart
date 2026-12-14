import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';
import 'package:ramro_postal_service/features/profile/data/models/update_profile_request.dart';
import 'package:ramro_postal_service/features/search/presentation/bindings/search_binding.dart';

import '../../../../core/widgets/data_freshness_notice.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_state.dart';
import '../../../../core/widgets/outline_small_button.dart';
import '../../../../core/utils/app_url.dart';
import '../../../search/data/models/search_response.dart';
import '../../../search/presentation/pages/google_search_screen.dart';
import '../controllers/profile_controller.dart';

class ProfileScreen extends GetView<ProfileController> {
  const ProfileScreen({super.key});

  bool get _isEditing => !controller.isButtonVisible.value;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appTheme.gray25,
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: appTheme.gray25,
        automaticallyImplyLeading: false,
        leadingWidth: AppSizes.avatarXl,
        leading: Padding(
          padding: AppSpacing.symmetric(
            vertical: AppSpacing.sm,
            horizontal: AppSpacing.sm + AppSpacing.xxs,
          ),
          child: Material(
            color: appTheme.gray50,
            borderRadius: AppRadius.cardRadius,
            child: InkWell(
              borderRadius: AppRadius.cardRadius,
              onTap: () => Navigator.pop(context),
              child: SizedBox(
                width: AppSpacing.colossal,
                height: AppSpacing.colossal,
                child: Icon(Icons.arrow_back, color: appTheme.black),
              ),
            ),
          ),
        ),
        title: Text(
          'My profile',
          style: TextStyle(color: appTheme.black, fontWeight: FontWeight.w600),
        ),
      ),
      body: Obx(() {
        final snapshot = controller.profileSnapshot.value;
        final error = controller.profileError.value;
        if (snapshot == null && error != null) {
          return ErrorState(
            title: 'Could not load your profile',
            message: error,
            onRetry: controller.getprofile,
          );
        }
        if (snapshot == null) return const LoadingState();
        return _Body(controller: controller);
      }),
      bottomNavigationBar: Obx(() {
        if (!_isEditing) return const SizedBox.shrink();
        return _BottomActions(
          isLoading: controller.isUpdateLoading.value,
          onCancel: controller.handleClick, // toggles back to view mode
          onUpdate: () {
            final updateReq = UpdateProfileRequest(
              firstName: controller.firstNameController.text,
              lastName: controller.lastNameController.text,
              email: controller.emailController.text,
              address: controller.addressController.text,
              phone: controller.phoneController.text,
              imagePath: controller.selectedImagePath.value,
            );
            controller.updateProfile(updateReq);
          },
        );
      }),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.controller});
  final ProfileController controller;

  bool get _isEditing => !controller.isButtonVisible.value;
  bool get _isDriver => SStorageUtil.getUserRole() == 'driver';
  bool get _areProfileFieldsReadOnly => controller.isButtonVisible.value;
  bool get _isAddressReadOnly => _areProfileFieldsReadOnly || _isDriver;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: AppSpacing.only(
        left: AppSpacing.screenHorizontal,
        top: AppSpacing.sm,
        right: AppSpacing.screenHorizontal,
        bottom: AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(() {
            final snapshot = controller.profileSnapshot.value;
            if (snapshot?.isStale != true) return const SizedBox.shrink();
            return Padding(
              padding: AppSpacing.only(bottom: AppSpacing.md),
              child: DataFreshnessNotice(
                snapshot: snapshot,
                onRetry: controller.getprofile,
              ),
            );
          }),
          Obx(
            () => Align(
              alignment: Alignment.center,
              child: _ProfileHeader(
                firstName: controller.resultList.subject.value?.firstName ?? '',
                lastName: controller.resultList.subject.value?.lastName ?? '',
                email: controller.resultList.subject.value?.email ?? '',
                imageUrl: controller.resultList.subject.value?.image ?? '',
                selectedImagePath: controller.selectedImagePath.value,
                showEditButton: controller.isButtonVisible.value,
                canEdit: controller.canEditProfile,
                onEditTap: controller.handleClick,
                onImageTap: () => _showImageSourceSheet(context, controller),
              ),
            ),
          ),

          AppSpacing.gapLg,

          _FieldLabel('Enter full name'),
          AppSpacing.gapXs,
          Column(
            children: [
              Obx(
                () => CustomTextFormField(
                  controller: controller.firstNameController,
                  hint: 'First name',
                  onChanged: (_) {},
                  validator: null,
                  isReadOnly: _areProfileFieldsReadOnly,
                ),
              ),
              Obx(
                () => CustomTextFormField(
                  controller: controller.lastNameController,
                  hint: 'Last name',
                  onChanged: (_) {},
                  validator: null,
                  isReadOnly: _areProfileFieldsReadOnly,
                ),
              ),
            ],
          ),

          // ===== Email =====
          _FieldLabel('Email address'),
          Obx(
            () => CustomTextFormField(
              controller: controller.emailController,
              hint: 'Enter email address',
              isReadOnly: _areProfileFieldsReadOnly,
            ),
          ),

          // ===== Phone (read-only) =====
          _FieldLabel('Phone number'),
          Obx(
            () => CustomTextFormField(
              controller: controller.phoneController,
              hint: 'Phone number',
              isReadOnly: _areProfileFieldsReadOnly,
            ),
          ),

          // ===== Address (opens search) =====
          _FieldLabel('Address'),
          Obx(
            () => _TapToPickField(
              controller: controller.addressController,
              hint: 'Enter your address',
              isReadOnly: _isAddressReadOnly,
              onTap: !_isAddressReadOnly
                  ? () async {
                      final result = await Get.to(
                        () => const GoogleSearchScreen(pickAddress: true),
                        binding: SearchBinding(),
                      );
                      if (result != null && result is SearchAddress) {
                        controller.selectedAddress = result;
                        controller.addressController.text =
                            result.fullAddressDetail ??
                            result.locationName ??
                            '';
                      }
                    }
                  : null,
            ),
          ),

          SizedBox(height: _isEditing ? AppSizes.logoLg : AppSpacing.lg),
        ],
      ),
    );
  }

  void _showImageSourceSheet(
    BuildContext context,
    ProfileController controller,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: appTheme.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: AppSpacing.cardInsets,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Update profile photo',
                style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                  color: appTheme.black,
                  fontWeight: FontWeight.w700,
                ),
              ),
              AppSpacing.gapXs,
              Text(
                'Choose a clear photo from your camera or gallery.',
                style: Theme.of(
                  sheetContext,
                ).textTheme.bodySmall?.copyWith(color: appTheme.gray600),
              ),
              AppSpacing.gapLg,
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Camera',
                      variant: AppButtonVariant.outlined,
                      icon: Icon(
                        Icons.photo_camera_outlined,
                        color: appTheme.orangeBase,
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        controller.pickProfileImage(ImageSource.camera);
                      },
                    ),
                  ),
                  AppSpacing.horizontalGapMd,
                  Expanded(
                    child: AppButton(
                      label: 'Gallery',
                      icon: Icon(
                        Icons.photo_library_outlined,
                        color: appTheme.white,
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        controller.pickProfileImage(ImageSource.gallery);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.imageUrl,
    required this.selectedImagePath,
    required this.showEditButton,
    required this.canEdit,
    required this.onEditTap,
    required this.onImageTap,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String imageUrl;
  final String? selectedImagePath;
  final bool showEditButton;
  final bool canEdit;
  final VoidCallback onEditTap;
  final VoidCallback onImageTap;

  @override
  Widget build(BuildContext context) {
    final imageProvider = _imageProvider();
    return Padding(
      padding: AppSpacing.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: AppSpacing.lg + AppSpacing.xxs,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: AppSpacing.all(AppSpacing.xxs),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: appTheme.white,
                  border: Border.all(color: appTheme.gray200),
                ),
                child: CircleAvatar(
                  radius: AppSpacing.mega + AppSpacing.xxs,
                  backgroundColor: appTheme.gray100,
                  backgroundImage: imageProvider,
                  child: imageProvider == null
                      ? Icon(
                          Icons.person_rounded,
                          size: AppSizes.iconXl,
                          color: appTheme.gray500,
                        )
                      : null,
                ),
              ),
              if (!showEditButton)
                Positioned(
                  right: -AppSpacing.xxs,
                  bottom: AppSpacing.xxs,
                  child: Material(
                    color: appTheme.orangeBase,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: InkWell(
                      onTap: onImageTap,
                      customBorder: const CircleBorder(),
                      child: Padding(
                        padding: AppSpacing.all(AppSpacing.sm),
                        child: Icon(
                          Icons.camera_alt_rounded,
                          size: AppSizes.iconSm,
                          color: appTheme.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (!showEditButton) ...[
            AppSpacing.gapSm,
            Text(
              'Tap the camera to change photo',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: appTheme.gray600),
            ),
          ],
          AppSpacing.gapSm,

          // Edit chip (centered)
          if (showEditButton && canEdit)
            OutlineSmallButton(
              icon: Icons.edit,
              label: ' Edit profile',
              onTap: onEditTap,
            ),
        ],
      ),
    );
  }

  ImageProvider<Object>? _imageProvider() {
    final localPath = selectedImagePath?.trim() ?? '';
    if (localPath.isNotEmpty) return FileImage(File(localPath));
    final networkUrl = AppUrl.resolveMedia(imageUrl);
    if (networkUrl.isEmpty) return null;
    return NetworkImage(networkUrl);
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.only(
        top: AppSpacing.md + AppSpacing.xxs,
        bottom: AppSpacing.xs,
      ),
      child: Text(
        text,
        style: TextStyle(
          color: appTheme.black,
          fontSize: AppTheme.light.textTheme.bodyMedium?.fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Tappable, read-only field that opens place picker (Address)
class _TapToPickField extends StatelessWidget {
  const _TapToPickField({
    required this.controller,
    required this.hint,
    required this.onTap,
    this.isReadOnly = false,
  });

  final TextEditingController controller;
  final String hint;
  final bool? isReadOnly;
  final VoidCallback? onTap;

  OutlineInputBorder _border(Color c) => OutlineInputBorder(
    borderRadius: AppRadius.textFieldRadius,
    borderSide: BorderSide(color: c, width: 1),
  );

  @override
  Widget build(BuildContext context) {
    final border = appTheme.gray400;
    return GestureDetector(
      onTap: onTap,
      child: AbsorbPointer(
        child: TextFormField(
          controller: controller,
          readOnly: isReadOnly ?? false,
          style: CustomTextStyles.bodyMediumBlack14_400,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: AppSpacing.inputContentPadding,
            filled: true,
            fillColor: appTheme.white,

            hintText: hint,
            hintStyle: CustomTextStyles.bodyMediumGray600,
            suffixIcon: Icon(
              Icons.location_on_outlined,
              size: AppSizes.iconMd,
              color: appTheme.gray500,
            ),
            border: _border(border),
            enabledBorder: _border(border),
            focusedBorder: _border(border),
          ),
        ),
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.isLoading,
    required this.onCancel,
    required this.onUpdate,
  });

  final bool isLoading;
  final VoidCallback onCancel;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: AppSpacing.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            // Cancel (outlined)
            Expanded(
              child: OutlinedButton(
                onPressed: isLoading ? null : onCancel,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                  side: BorderSide(color: appTheme.orange25, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  backgroundColor: appTheme.white,
                  foregroundColor: appTheme.orangeBase,
                ),
                child: Text(
                  'Cancel',
                  style: CustomTextStyles.bodyMediumBlack14_400.copyWith(
                    color: appTheme.orangeBase,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            AppSpacing.horizontalGapMd,
            // Update (filled orange)
            Expanded(
              child: ElevatedButton(
                onPressed: isLoading ? null : onUpdate,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                  elevation: 0,
                  backgroundColor: appTheme.orangeBase,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  foregroundColor: appTheme.white,
                ),
                child: Text(
                  isLoading ? 'Updating...' : 'Update profile',
                  style: CustomTextStyles.bodyLargeButton500.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
