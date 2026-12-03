require 'xcodeproj'

root = File.expand_path(__dir__)
project = Xcodeproj::Project.new(File.join(root, 'iOSBlinkIDIntegration.xcodeproj'))
project.root_object.attributes['LastUpgradeCheck'] = '2700'
target = project.new_target(:application, 'iOSBlinkIDIntegration', :ios, '16.0')
target.product_reference.name = 'iOSBlinkIDIntegration.app'

app = project.main_group.new_group('App', 'App')
%w[AppDelegate.swift SceneDelegate.swift ViewController.swift VerificationScreen.swift].each do |name|
  target.source_build_phase.add_file_reference(app.new_file(name))
end
app.new_file('Info.plist')

{
  'Localizable.strings' => %w[en es es-419],
  'InfoPlist.strings' => %w[es es-419]
}.each do |name, locales|
  group = app.new_variant_group(name)
  locales.each do |locale|
    ref = group.new_file("#{locale}.lproj/#{name}")
    ref.name = locale
  end
  target.resources_build_phase.add_file_reference(group)
end

reference = project.new(Xcodeproj::Project::Object::XCRemoteSwiftPackageReference)
reference.repositoryURL = 'https://github.com/Becomedigital/BecomeDigitalSDKAutoCaptureOCR-iOS'
reference.requirement = { 'kind' => 'exactVersion', 'version' => '5.3.4' }
project.root_object.package_references << reference
product = project.new(Xcodeproj::Project::Object::XCSwiftPackageProductDependency)
product.package = reference
product.product_name = 'BDIdentityVerification'
target.package_product_dependencies << product
build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
build_file.product_ref = product
target.frameworks_build_phase.files << build_file

local_configuration = target.new_shell_script_build_phase('Copy local demo configuration')
local_configuration.always_out_of_date = '1'
local_configuration.shell_script = <<~'SH'
  set -eu
  for name in DemoConfiguration.plist com.become.blinkid.key.txt; do
    source_file="${PROJECT_DIR}/App/${name}"
    destination_file="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/${name}"
    if [ -f "${source_file}" ]; then
      install -m 600 "${source_file}" "${destination_file}"
    else
      rm -f "${destination_file}"
    fi
  done
SH

target.build_configurations.each do |configuration|
  configuration.build_settings.merge!({
    'PRODUCT_BUNDLE_IDENTIFIER' => 'com.example.become.integration',
    'INFOPLIST_FILE' => 'App/Info.plist',
    'GENERATE_INFOPLIST_FILE' => 'NO',
    'SWIFT_VERSION' => '5.0',
    'TARGETED_DEVICE_FAMILY' => '1',
    'IPHONEOS_DEPLOYMENT_TARGET' => '16.0',
    'CODE_SIGN_STYLE' => 'Automatic',
    'ALWAYS_EMBED_SWIFT_STANDARD_LIBRARIES' => 'YES'
  })
end
project.save
