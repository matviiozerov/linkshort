// навантажувальний тест: переходи за посиланнями і запити статистики
// BASE_URL=http://localhost:8090 k6 run tests/k6/load.js
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE = __ENV.BASE_URL || 'http://localhost:8000';

export const options = {
  stages: [
    { duration: '10s', target: 20 },
    { duration: '30s', target: 20 },
    { duration: '10s', target: 0 },
  ],
  thresholds: {
    http_req_failed: ['rate<0.01'],
    'http_req_duration{name:redirect}': ['p(95)<300'],
    'http_req_duration{name:stats}': ['p(95)<500'],
    checks: ['rate>0.99'],
  },
};

export function setup() {
  const res = http.post(`${BASE}/api/links`, JSON.stringify({ url: 'https://example.com/k6' }), {
    headers: { 'Content-Type': 'application/json' },
  });
  check(res, { 'посилання створено': (r) => r.status === 201 });
  return { code: res.json('code') };
}

export default function (data) {
  if (Math.random() < 0.8) {
    const res = http.get(`${BASE}/${data.code}`, { redirects: 0, tags: { name: 'redirect' } });
    check(res, { 'редірект 307': (r) => r.status === 307 });
  } else {
    const res = http.get(`${BASE}/api/links/${data.code}/stats`, { tags: { name: 'stats' } });
    check(res, { 'статистика 200': (r) => r.status === 200 });
  }
  sleep(0.5);
}
