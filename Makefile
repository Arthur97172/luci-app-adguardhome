#
# Copyright (C) 2026 Arthur97172 <Arthur97172@users.noreply.github.com>
#
# This is free software, licensed under the GNU General Public License v3.0
# (SPDX: GPL-3.0-only).
#

include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-adguardhome
PKG_VERSION:=1.0.0
PKG_RELEASE:=1

PKG_LICENSE:=GPL-3.0-only
PKG_LICENSE_FILES:=LICENSE
PKG_MAINTAINER:=Arthur97172 <Arthur97172@users.noreply.github.com>

PKG_BUILD_DEPENDS:=luci-base/host

include $(INCLUDE_DIR)/package.mk

define Package/luci-app-adguardhome
	SECTION:=luci
	CATEGORY:=LuCI
	SUBMENU:=3. Applications
	TITLE:=LuCI support for AdGuard Home
	PKGARCH:=all
	DEPENDS:=+luci-base +rpcd-mod-ucode +ucode-mod-uloop +uclient-fetch +jsonfilter +flock +ca-bundle +!(PACKAGE_libustream-openssl||PACKAGE_libustream-wolfssl):libustream-mbedtls +tar
endef

define Package/luci-app-adguardhome/description
	Manage AdGuard Home from LuCI: service settings, core updates,
	YAML configuration, runtime log and backup/restore.
	The AdGuard Home core binary is not included.
endef

define Package/luci-i18n-adguardhome-zh-cn
	SECTION:=luci
	CATEGORY:=LuCI
	HIDDEN:=1
	TITLE:=AdGuard Home - Simplified Chinese translation
	PKGARCH:=all
	DEPENDS:=luci-app-adguardhome
	DEFAULT:=LUCI_LANG_zh_Hans
endef

define Package/luci-i18n-adguardhome-zh-cn/description
	Simplified Chinese (zh_Hans) translation for luci-app-adguardhome.
endef

define Build/Prepare
endef

define Build/Compile
endef

define Package/luci-app-adguardhome/conffiles
/etc/config/AdGuardHome
endef

define Package/luci-app-adguardhome/install
	cp -pR $(CURDIR)/root/* $(1)/
	sh $(CURDIR)/scripts/stamp-release.sh \
		$(1)/www/luci-static/resources/view/adguardhome/status.js \
		"v$(PKG_VERSION)-$(PKG_RELEASE)"
endef

define Package/luci-i18n-adguardhome-zh-cn/install
	$(INSTALL_DIR) $(1)/usr/lib/lua/luci/i18n
	po2lmo $(CURDIR)/po/zh_Hans/adguardhome.po \
		$(1)/usr/lib/lua/luci/i18n/adguardhome.zh-cn.lmo
endef

define Package/luci-app-adguardhome/postinst
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] && exit 0

/etc/init.d/AdGuardHome enable >/dev/null 2>&1

enable=$$(uci get AdGuardHome.AdGuardHome.enabled 2>/dev/null)
if [ "$$enable" = "1" ]; then
	/etc/init.d/AdGuardHome reload
fi

# Remove the former menu definition when upgrading.
rm -f /usr/share/luci/menu.d/luci-app-adguardhome-js.json
rm -f /tmp/luci-indexcache /tmp/luci-indexcache.*
rm -f /tmp/luci-modulecache/*
/etc/init.d/rpcd reload

exit 0
endef

define Package/luci-app-adguardhome/prerm
#!/bin/sh
if [ -z "$${IPKG_INSTROOT}" ]; then
	/etc/init.d/AdGuardHome disable
	/etc/init.d/AdGuardHome stop 2>/dev/null || true

	uci -q batch <<-EOF >/dev/null 2>&1
	delete ucitrack.@AdGuardHome[-1]
	commit ucitrack
EOF
fi

exit 0
endef

define Package/luci-app-adguardhome/postrm
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] && exit 0

# opkg runs this script as "postrm remove" on removal but also as
# "postrm upgrade|abort-upgrade|abort-install|disappear ..." while upgrading
# or rolling a failed install back. apk has separate upgrade hooks and calls
# this script without arguments. Only purge the configuration in the former
# case; everything else must keep it.
case "$$1" in
	""|remove)
		;;
	*)
		exit 0
		;;
esac

# The configuration is registered as a conffile so that upgrades and package
# reinstalls keep it. Removing the package should leave nothing behind.
rm -f /etc/config/AdGuardHome /etc/config/AdGuardHome-opkg

# Drop the cached LuCI menus so the Services entry disappears immediately.
rm -f /tmp/luci-indexcache /tmp/luci-indexcache.*
rm -f /tmp/luci-modulecache/*

# Invalidate every rpcd session. The browser is signed out on its next request
# and returns to the login page instead of showing a broken menu entry.
if command -v ubus >/dev/null 2>&1; then
	ubus call session list 2>/dev/null |
		sed -n 's/.*"ubus_rpc_session"[[:space:]]*:[[:space:]]*"\([0-9a-fA-F]\{32\}\)".*/\1/p' |
		sort -u |
		while read -r sid; do
			case "$$sid" in
				00000000000000000000000000000000|"")
					continue
					;;
			esac
			ubus call session destroy "{\"ubus_rpc_session\":\"$$sid\"}" >/dev/null 2>&1
		done
fi

exit 0
endef

$(eval $(call BuildPackage,luci-app-adguardhome))

$(eval $(call BuildPackage,luci-i18n-adguardhome-zh-cn))
