Pod::Spec.new do |s|
  s.name             = 'serlink_argon2'
  s.version          = '0.1.0'
  s.summary          = 'Native C11 RFC 9106 Argon2id FFI plugin for Serlink.'
  s.description      = <<-DESC
Native C11 RFC 9106 Argon2id FFI plugin for Serlink vault key derivation.
                       DESC
  s.homepage         = 'https://serlink.alkinum.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'BackRunner' => 'dev@backrunner.top' }

  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.resource_bundles = {
    'serlink_argon2_privacy' => ['Resources/PrivacyInfo.xcprivacy']
  }
  s.dependency 'FlutterMacOS'

  s.platform = :osx, '12.0'
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'CLANG_C_LANGUAGE_STANDARD' => 'c11',
    'GCC_OPTIMIZATION_LEVEL' => '3'
  }
end
