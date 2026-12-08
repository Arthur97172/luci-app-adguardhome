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

AGH_RELEASE_REPO:=Arthur97172/luci-app-adguardhome
export AGH_RELEASE_REPO
PKG_CONFIG_DEPENDS:=AGH_RELEASE_REPO

PKG_BUILD_DEPENDS:=luci-base/host

include $(INCLUDE_DIR)/package.mk

define Package/luci-app-adguardhome
	SECTION:=luci
	CATEGORY:=LuCI
	SUBMENU:=3. Applications
	TITLE:=LuCI app for AdGuardHome
	PKG_MAINTAINER:=https://github.com/Arthur97172/luci-app-adguardhome
	PKGARCH:=all
	DEPENDS:=+luci-base +rpcd-mod-ucode +ucode-mod-uloop +uclient-fetch +jsonfilter +flock +ca-bundle +!(PACKAGE_libustream-openssl||PACKAGE_libustream-wolfssl):libustream-mbedtls +tar
endef

define Package/luci-app-adguardhome/description
	LuCI support for AdGuardHome (nftables-based DNS redirect).
	This package does NOT include the AdGuardHome core binary.
endef

define Package/luci-i18n-adguardhome-zh-cn
	SECTION:=luci
	CATEGORY:=LuCI
	HIDDEN:=1
	TITLE:=AdGuardHome - Simplified Chinese translation
	PKGARCH:=all
	DEPENDS:=luci-app-adguardhome
	DEFAULT:=LUCI_LANG_zh_Hans
endef

define Package/luci-i18n-adguardhome-zh-cn/description
	Simplified Chinese translation for luci-app-adguardhome.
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
	po2lmo $(CURDIR)/po/zh-cn/AdGuardHome.po \
		$(1)/usr/lib/lua/luci/i18n/AdGuardHome.zh-cn.lmo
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

$(eval $(call BuildPackage,luci-app-adguardhome))

$(eval $(call BuildPackage,luci-i18n-adguardhome-zh-cn))
