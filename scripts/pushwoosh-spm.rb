# Podfile helper for React Native 0.75+: moves the app to the Pushwoosh Swift package and links it.
#
# Loading this file is the opt-in: the plugin's podspec takes the native SDK through
# `spm_dependency` only when `pushwoosh_spm_post_install` is defined by the time CocoaPods evaluates
# it, so the `require` belongs at the top level of the Podfile; without it the podspec stays on the
# CocoaPods trunk pods. `spm_dependency` is what React Native resolves
# into the Pods project only. The plugin compiles against the package there, but the package's
# products are dynamic frameworks: the app target links them, Xcode embeds the package products
# a target links, and a notification service extension has to link them too. This helper does
# that in post_install:
#
#   require_relative '../node_modules/pushwoosh-react-native-plugin/scripts/pushwoosh-spm'
#
#   post_install do |installer|
#     react_native_post_install(installer, config[:reactNativePath], :mac_catalyst_enabled => false)
#     pushwoosh_spm_post_install(installer, extra_targets: ['NotificationService'], in_app: true)
#   end
#
# `in_app: true` also links the optional PushwooshInApp product into the app targets, never into
# extra_targets; removing the flag takes it out again on the next pod install.
#
# `geozones: true` adds the separate PushwooshGeozones-XCFramework package at the version of the
# Pushwoosh package and links its PushwooshGeozones product into the same targets, extra_targets
# included; `geozones: false` takes the product and the package out again on the next pod install.
# Without the option the helper leaves Geozones as they are, so a package added in Xcode by hand stays.
#
# It runs after react_native_post_install because that is where React Native records the package
# in the Pods project; the package version is read from there, so the podspec stays the only
# place that pins it. On React Native below 0.75 there is no package and the helper does nothing.
# When the plugin's pod builds into its own folder (use_frameworks!, or a static library on React
# Native 0.86 and older) it also adds a build phase to that pod target that removes the duplicate
# package .signature files, which otherwise fail `xcodebuild archive`.
# A second pod install changes nothing: the reference and the products are added once.
require 'xcodeproj'

module PushwooshSPM
  PACKAGE_URL = 'https://github.com/Pushwoosh/Pushwoosh-XCFramework.git'.freeze
  PLUGIN_POD = 'pushwoosh-react-native-plugin'.freeze
  PLUGIN_MODULE = 'pushwoosh_react_native_plugin'.freeze
  PRODUCTS = %w[PushwooshFramework PushwooshCore PushwooshBridge PushwooshInboxKit].freeze
  TRUNK_PODS = %w[PushwooshXCFramework].freeze
  IN_APP_PRODUCT = 'PushwooshInApp'.freeze
  GEOZONES_URL = 'https://github.com/Pushwoosh/PushwooshGeozones-XCFramework.git'.freeze
  GEOZONES_PRODUCT = 'PushwooshGeozones'.freeze
  SIGNATURE_PHASE = 'Drop duplicate Pushwoosh xcframework signatures'.freeze
  SIGNATURE_SCRIPT = 'rm -f "${CONFIGURATION_BUILD_DIR}"/Pushwoosh*.xcframework-*.signature'.freeze

  module_function

  def post_install(installer, extra_targets: [], in_app: false, geozones: nil)
    unless [true, false].include?(in_app)
      raise "pushwoosh_spm_post_install: in_app must be true or false, got #{in_app.inspect}"
    end
    unless [true, false, nil].include?(geozones)
      raise "pushwoosh_spm_post_install: geozones must be true, false or nil, got #{geozones.inspect}"
    end
    package = installer.pods_project && find_package(installer.pods_project)
    unless package
      if in_app
        log 'in_app: true needs the Swift package (React Native 0.75+ with this helper); ' \
            'PushwooshInApp is not linked'
      end
      if geozones
        log 'geozones: true needs the Swift package (React Native 0.75+ with this helper); ' \
            'PushwooshGeozones is not linked'
      end
      log 'no Pushwoosh package in the Pods project (React Native below 0.75, or the helper ran ' \
          'before react_native_post_install): nothing to do'
      return
    end
    requirement = checked_requirement(package.requirement)
    warn_about_trunk_pods(installer)
    relink_flattened_module_map(installer)
    drop_duplicate_signatures(installer)
    apps = app_targets(installer)
    targets_by_project(installer, extra_targets).each do |project, targets|
      reference = ensure_package(project, requirement)
      targets.each { |target| ensure_products(project, target, reference) }
      native_targets(project).each do |target|
        if in_app && apps.include?(target)
          ensure_product(project, target, reference, IN_APP_PRODUCT)
        else
          remove_product(target, IN_APP_PRODUCT)
        end
      end
      link_geozones(project, targets, requirement, geozones) unless geozones.nil?
      project.save
    end
  end

  def find_package(project, url = PACKAGE_URL)
    find_packages(project, url).first
  end

  def find_packages(project, url = PACKAGE_URL)
    project.root_object.package_references.select do |reference|
      reference.is_a?(Xcodeproj::Project::Object::XCRemoteSwiftPackageReference) &&
        same_repository?(reference.repositoryURL, url)
    end
  end

  # A reference added by hand may spell the same repository without `.git`, with a trailing
  # slash or in another case; all of them are the package, not a second one.
  def same_repository?(url, package_url = PACKAGE_URL)
    normalize_url(url) == normalize_url(package_url)
  end

  def normalize_url(url)
    url.to_s.downcase.sub(%r{/+\z}, '').sub(/\.git\z/, '')
  end

  # The user targets of every Pods target that links the plugin, plus extra_targets by name.
  def targets_by_project(installer, extra_targets)
    projects = installer.aggregate_targets.map(&:user_project).compact.uniq
    result = Hash.new { |hash, project| hash[project] = [] }
    installer.aggregate_targets.each do |aggregate|
      next unless aggregate.pod_targets.any? { |pod| pod.pod_name == PLUGIN_POD }
      aggregate.user_targets.each { |target| add_target(result, aggregate.user_project, target) }
    end
    extra_targets.each do |name|
      target = projects.flat_map(&:targets).find { |candidate| candidate.name == name }
      unless target
        known = projects.flat_map(&:targets).map(&:name).join(', ')
        raise "pushwoosh_spm_post_install: no target named '#{name}' (extra_targets); " \
              "the project has: #{known}"
      end
      add_target(result, target.project, target)
    end
    result
  end

  def app_targets(installer)
    installer.aggregate_targets.flat_map do |aggregate|
      next [] unless aggregate.pod_targets.any? { |pod| pod.pod_name == PLUGIN_POD }
      aggregate.user_targets.select do |target|
        target.respond_to?(:product_type) &&
          target.product_type == Xcodeproj::Constants::PRODUCT_TYPE_UTI[:application]
      end
    end.uniq
  end

  # Aggregate and legacy targets (SwiftLint, run scripts) cannot link package products.
  def native_targets(project)
    project.targets.grep(Xcodeproj::Project::Object::PBXNativeTarget)
  end

  def add_target(result, project, target)
    result[project] << target unless result[project].include?(target)
  end

  # A hand-edited project can carry a reference without a requirement, and the nil used to reach
  # requirement['kind'] as a NoMethodError in the middle of pod install.
  def checked_requirement(requirement)
    unless requirement.is_a?(Hash) && requirement['kind']
      raise 'pushwoosh_spm_post_install: the Pushwoosh package in the Pods project has no version ' \
            "requirement (#{requirement.inspect}). The plugin's podspec pins it through " \
            'spm_dependency, so re-run pod install on an unmodified Pods project.'
    end
    requirement
  end

  def describe(requirement)
    "#{requirement['kind']} #{requirement['version'] || requirement['minimumVersion']}".strip
  end

  def ensure_package(project, requirement, url = PACKAGE_URL)
    reference = find_package(project, url)
    if reference.nil?
      reference = project.new(Xcodeproj::Project::Object::XCRemoteSwiftPackageReference)
      reference.repositoryURL = url
      reference.requirement = requirement.dup
      project.root_object.package_references << reference
      log "adding #{url} (#{describe(requirement)}) to #{File.basename(project.path)}"
    else
      if reference.repositoryURL != url
        log "rewriting #{reference.repositoryURL} to #{url} in #{File.basename(project.path)}"
        reference.repositoryURL = url
      end
      if reference.requirement != requirement
        log "aligning the #{url} requirement in #{File.basename(project.path)} with the podspec " \
            "(#{describe(requirement)})"
        reference.requirement = requirement.dup
      end
    end
    drop_duplicate_packages(project, reference, url)
    reference
  end

  # Adding the package by hand and then letting the helper run leaves two references to the same
  # repository, and Xcode refuses to resolve a project that declares one package identity twice.
  def drop_duplicate_packages(project, keep, url = PACKAGE_URL)
    duplicates = find_packages(project, url).reject { |reference| reference == keep }
    return if duplicates.empty?
    log "removing #{duplicates.size} duplicate reference(s) to #{url} in " \
        "#{File.basename(project.path)}"
    native_targets(project).each { |target| repoint_products(target, keep, duplicates) }
    duplicates.each { |reference| remove_package(project, reference) }
  end

  def remove_package(project, reference)
    project.root_object.package_references.delete(reference)
    reference.remove_from_project
  end

  # The geozones package declares no dependency on the Pushwoosh package, whose frameworks it links
  # at run time, so this requirement is the only thing that keeps the two versions equal.
  def link_geozones(project, targets, requirement, enabled)
    if enabled
      reference = ensure_package(project, requirement, GEOZONES_URL)
      targets.each { |target| ensure_product(project, target, reference, GEOZONES_PRODUCT) }
      return
    end
    packages = find_packages(project, GEOZONES_URL)
    native_targets(project).each { |target| remove_product(target, GEOZONES_PRODUCT, packages) }
    packages.each do |reference|
      log "removing #{reference.repositoryURL} from #{File.basename(project.path)}"
      remove_package(project, reference)
    end
  end

  def repoint_products(target, keep, duplicates)
    target.package_product_dependencies.to_a.each do |dependency|
      next unless duplicates.include?(dependency.package)
      twin = target.package_product_dependencies.find do |candidate|
        candidate != dependency && candidate.product_name == dependency.product_name &&
          candidate.package == keep
      end
      if twin
        drop_product(target, dependency)
      else
        dependency.package = keep
      end
    end
  end

  def drop_product(target, dependency)
    phase = target.frameworks_build_phase
    phase.files.to_a.each { |file| phase.files.delete(file) if file.product_ref == dependency }
    target.package_product_dependencies.delete(dependency)
    dependency.remove_from_project
  end

  def ensure_products(project, target, reference)
    PRODUCTS.each { |name| ensure_product(project, target, reference, name) }
  end

  def ensure_product(project, target, reference, name)
    dependency = target.package_product_dependencies.find { |candidate| candidate.product_name == name }
    unless dependency
      dependency = project.new(Xcodeproj::Project::Object::XCSwiftPackageProductDependency)
      dependency.product_name = name
      target.package_product_dependencies << dependency
      log "adding #{name} to #{target.name}"
    end
    dependency.package = reference
    phase = target.frameworks_build_phase
    return if phase.files.any? { |file| file.product_ref == dependency }
    file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
    file.product_ref = dependency
    phase.files << file
  end

  # With packages given, a product of that name from any other package (a local copy, a fork) stays.
  def remove_product(target, name, packages = nil)
    target.package_product_dependencies.to_a.each do |dependency|
      next unless dependency.product_name == name
      next if packages && !packages.include?(dependency.package)
      log "removing #{name} from #{target.name}"
      drop_product(target, dependency)
    end
  end

  # React Native 0.87 builds a pod with a Swift package into the products root and moves the apps'
  # module map flags to <pod>.modulemap there, but the plugin's map is named after its module
  # (underscores), not its pod (dashes), so that rewrite misses it and every app target fails with
  # "module map file not found". The in-memory configs are edited, as React Native does, because
  # later post_install steps save the same objects again.
  def relink_flattened_module_map(installer)
    plugin = installer.pods_project.targets.find { |target| target.name == PLUGIN_POD }
    return unless plugin && flattened?(plugin)
    nested = "${PODS_CONFIGURATION_BUILD_DIR}/#{PLUGIN_POD}/#{PLUGIN_MODULE}.modulemap"
    flat = "${PODS_CONFIGURATION_BUILD_DIR}/#{PLUGIN_MODULE}.modulemap"
    installer.aggregate_targets.each do |aggregate|
      aggregate.xcconfigs.each do |config_name, config|
        changed = false
        %w[OTHER_CFLAGS OTHER_SWIFT_FLAGS].each do |key|
          value = config.attributes[key]
          next unless value && value.include?(nested)
          config.attributes[key] = value.gsub(nested, flat)
          changed = true
        end
        config.save_as(Pathname.new(aggregate.xcconfig_path(config_name))) if changed
      end
    end
  end

  def flattened?(plugin)
    plugin.build_configurations.any? do |config|
      config.build_settings['CONFIGURATION_BUILD_DIR'] == '${PODS_CONFIGURATION_BUILD_DIR}'
    end
  end

  # A plugin pod that builds into its own folder (a framework, or a static library on React Native
  # 0.86 and older and under Expo's use_frameworks!) gets its own copy of each package .signature,
  # so the archive's SignatureCollection sees it twice and fails with `... couldn't be copied to
  # "Signatures" because an item with the same name already exists` (SDK-1233). A plugin flattened
  # into the products dir (React Native 0.87) shares the app's only copies, so it gets no phase.
  # Edited in memory, not saved: CocoaPods writes the Pods project after the post_install hooks, as
  # relink_flattened_module_map relies on.
  def drop_duplicate_signatures(installer)
    plugin = installer.pods_project.targets.find { |target| target.name == PLUGIN_POD }
    return if plugin.nil? || flattened?(plugin)
    existing = plugin.shell_script_build_phases.find { |phase| phase.name == SIGNATURE_PHASE }
    if existing
      existing.shell_script = SIGNATURE_SCRIPT
      return
    end
    phase = plugin.new_shell_script_build_phase(SIGNATURE_PHASE)
    phase.shell_script = SIGNATURE_SCRIPT
    phase.always_out_of_date = '1'
    log "#{PLUGIN_POD} builds into its own folder: a build phase drops its duplicate Pushwoosh .xcframework signatures"
  end

  def warn_about_trunk_pods(installer)
    found = installer.pod_targets.map(&:pod_name).uniq & TRUNK_PODS
    return if found.empty?
    log_warning "#{found.join(', ')} from CocoaPods trunk is installed next to the Swift package; " \
                'remove the pod line(s) from the Podfile. Left in an app target the build fails ' \
                "with 'Multiple commands produce ... PushwooshFramework.framework'; left in an " \
                'extension target it builds, but that target keeps the frozen trunk version ' \
                'instead of the one the package pins'
  end

  def log(message)
    line = "[Pushwoosh SPM] #{message}"
    defined?(Pod::UI) ? Pod::UI.puts(line) : puts(line)
  end

  # Pod::UI.warn is replayed in the [!] block at the end of pod install, where it is not lost.
  def log_warning(message)
    line = "[Pushwoosh SPM] WARNING: #{message}"
    defined?(Pod::UI) ? Pod::UI.warn(line) : warn(line)
  end
end

def pushwoosh_spm_post_install(installer, extra_targets: [], in_app: false, geozones: nil)
  PushwooshSPM.post_install(installer, extra_targets: extra_targets, in_app: in_app, geozones: geozones)
end
