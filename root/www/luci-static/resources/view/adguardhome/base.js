'use strict';
'require view';
'require form';
'require rpc';
'require view/adguardhome/status as status';

var callInterfaces = rpc.declare({
	object: 'luci.adguardhome',
	method: 'getInterfaces',
	expect: { '': {} },
	reject: true
});

return view.extend({
	load: function() {
		return callInterfaces().catch(function() { return { interfaces: [] }; });
	},

	render: function(data) {
		let m, s, o;
		var interfaces = data.interfaces || [];

		m = new form.Map('AdGuardHome');

		s = m.section(
			form.TypedSection,
			'AdGuardHome',
			_('Basic Settings')
		);

		s.anonymous = true;
		s.addremove = false;
		s.renderContents = function(cfgsections, nodes) {
			var card = form.TypedSection.prototype.renderContents.call(this, cfgsections, nodes);
			card.classList.add('agh-compact-card', 'agh-base-card');
			var label = 'LuCI AdGuard Home ' + status.pluginVersion;
			card.appendChild(E('div', { 'class': 'agh-plugin-version' }, E('a', {
				'href': status.repositoryURL,
				'target': '_blank',
				'rel': 'noopener noreferrer',
				'aria-label': 'GitHub · ' + label
			}, E('span', { 'class': 'agh-plugin-label' }, label))));
			return card;
		};

		o = s.option(
			form.Value,
			'httpport',
			_('Browser management port')
		);
		o.datatype = 'port';
		o.placeholder = '3000';
		o.default = '3000';
		o.rmempty = false;

		o = s.option(
			form.ListValue,
			'redirect',
			_('DNS handling mode')
		);

		o.value('none', _('Do not handle DNS'));
		o.value('redirect', _('Forward port 53 requests through the firewall (recommended)'));
		o.value('dnsmasq-upstream', _('Run as dnsmasq upstream server'));
		o.value('exchange', _('Use port 53 instead of dnsmasq'));

		o.default = 'none';
		o.rmempty = false;

		o = s.option(
			form.DynamicList,
			'wan_ifname',
			_('Network devices excluded from forwarding'),
			_('DNS requests arriving on these network devices are not forwarded to AdGuardHome')
		);
		o.depends('redirect', 'redirect');
		o.retain = true;
		o.datatype = 'string';
		o.rmempty = true;
		interfaces.filter(function(name) { return name !== 'lo'; }).forEach(function(name) {
			o.value(name, name);
		});

		o = s.option(
			form.Value,
			'binpath',
			_('Bin Path')
		);
		o.default = '/opt/AdGuardHome/AdGuardHome';
		o.rmempty = false;

		o = s.option(
			form.Value,
			'configpath',
			_('Config Path')
		);
		o.default = '/etc/AdGuardHome/AdGuardHome.yaml';
		o.rmempty = false;

		o = s.option(
			form.Value,
			'workdir',
			_('Work dir')
		);
		o.default = '/usr/bin/AdGuardHome';
		o.rmempty = false;

		return m.render().then(function(node) {
			node.classList.add('agh-page');
			return E([E('link', {
				'rel': 'stylesheet', 'href': L.resource('view/adguardhome/compact.css')
			}), node]);
		});
	}
});
