extends RefCounted
class_name AppVersionInfo

const DEFAULT_VERSION: String = "7.0.0"
const COMPANY_NAME: String = "沧州旅者教育科技有限公司"


static func client_version() -> String:
	return str(
		ProjectSettings.get_setting(
			"application/config/version",
			DEFAULT_VERSION
		)
	)


static func content_version() -> String:
	return str(
		ProjectSettings.get_setting(
			"application/config/content_version",
			DEFAULT_VERSION
		)
	)


static func version_text() -> String:
	return "客户端 %s  ·  内容 %s" % [client_version(), content_version()]


static func footer_text() -> String:
	return "%s  ·  %s" % [COMPANY_NAME, version_text()]
