require 'xcodeproj'
project_path = 'ios/Runner.xcodeproj'
project = Xcodeproj::Project.open(project_path)
target = project.targets.first
group = project.main_group.find_subpath(File.join('Runner'), true)
file_ref = group.new_reference('SceneDelegate.swift')
target.add_file_references([file_ref])
project.save
puts "Added SceneDelegate.swift to project"
