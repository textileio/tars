Pod::Spec.new do |s|

  s.platform = :ios
  s.ios.deployment_target = '10.0'
  s.name = "tars"
  s.summary = "i am tars"

  s.version = "0.3.1"

  s.license = { :type => "MIT", :file => "LICENSE" }
  s.author = { "Andrew Hill" => "andrew@set.gl" }
  s.homepage = "http://set.gl"
  s.source = { :git => "git@gitlab.com:weareset/tars.git", :tag => "#{s.version}"}
  
  s.dependency 'RealmSwift'

  s.requires_arc = true
  s.source_files = "tars/**/*.{swift}"
end
