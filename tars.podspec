Pod::Spec.new do |s|

  s.platform = :ios
  s.ios.deployment_target = '10.0'
  s.name = "tars"
  s.summary = "i am tars"

  s.version = "0.1.4"

  s.license = { :type => "MIT", :file => "LICENSE" }
  s.author = { "Andrew Hill" => "andrew@set.gl" }
  s.homepage = "http://set.gl"
  s.source = { :git => "git@gitlab.com:weareset/tars.git", :tag => "#{s.version}"}

#  s.frameworks = ['ObjectMapper', 'RealmSwift']
  s.dependency 'ObjectMapper'
  s.dependency 'RealmSwift'

#  s.libraries = "ObjectMapper", "~> 2.2"
#  s.dependency = "RealmSwift", '~> 2.1'

  s.requires_arc = true
  s.source_files = "tars/**/*.{swift}"
end
