// Static example only. Prefer generating a real file with:
//   easyconnect-mac clash-direct
function main(config) {
  const gateway = "vpn.example.com";
  const directRule = `DOMAIN,${gateway},DIRECT`;

  if (!Array.isArray(config.rules)) config.rules = [];
  config.rules = config.rules.filter((rule) => rule !== directRule);
  config.rules.unshift(directRule);

  if (!config.dns || typeof config.dns !== "object") config.dns = {};
  if (!Array.isArray(config.dns["fake-ip-filter"])) {
    config.dns["fake-ip-filter"] = [];
  }
  config.dns["fake-ip-filter"] = config.dns["fake-ip-filter"].filter(
    (item) => item !== gateway && item !== "+" + gateway
  );
  config.dns["fake-ip-filter"].unshift(gateway);

  return config;
}
