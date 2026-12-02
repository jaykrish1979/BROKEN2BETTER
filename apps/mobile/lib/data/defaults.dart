const kDefaultApiBaseUrl = 'https://jasp.roavan.in/v1';
const kLegacyDropletApi = 'http://168.144.30.44:3000/v1';

const _retiredApiBaseUrls = {
  'http://10.0.2.2:3000/v1',
  kLegacyDropletApi,
};

/// Default mileage rate for this pass (INR / km). User can change it.
const kDefaultMileageRateInr = 12.0;

String normalizeApiBaseUrl(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty || _retiredApiBaseUrls.contains(value)) return kDefaultApiBaseUrl;
  return value;
}
