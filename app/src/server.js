'use strict';

const express = require('express');
const pinoHttp = require('pino-http');
const pino = require('pino');
const client = require('prom-client');

const port = Number(process.env.PORT) || 3000;
const env = process.env.NODE_ENV || 'development';

const logger = pino({
  level: process.env.LOG_LEVEL || 'info',
  base: { env, service: 'api' },
});

const registry = new client.Registry();
client.collectDefaultMetrics({ register: registry });

const httpRequests = new client.Counter({
  name: 'http_requests_total',
  help: 'Total HTTP requests',
  labelNames: ['method', 'route', 'status'],
  registers: [registry],
});

const httpDuration = new client.Histogram({
  name: 'http_request_duration_seconds',
  help: 'HTTP request latency',
  labelNames: ['method', 'route', 'status'],
  buckets: [0.01, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5],
  registers: [registry],
});

const app = express();
app.disable('x-powered-by');
app.use(pinoHttp({ logger }));

app.use((req, res, next) => {
  const end = httpDuration.startTimer();
  res.on('finish', () => {
    const labels = {
      method: req.method,
      route: req.route?.path || req.path,
      status: String(res.statusCode),
    };
    httpRequests.inc(labels);
    end(labels);
  });
  next();
});

app.get('/healthz', (_req, res) => res.json({ status: 'ok' }));

app.get('/readyz', (_req, res) => {
  // Plug in DB / downstream checks here.
  res.json({ status: 'ready' });
});

app.get('/metrics', async (_req, res) => {
  res.set('Content-Type', registry.contentType);
  res.end(await registry.metrics());
});

app.get('/', (_req, res) => res.json({ service: 'api', env }));

const server = app.listen(port, '0.0.0.0', () => {
  logger.info({ port }, 'server listening');
});

const shutdown = (signal) => {
  logger.info({ signal }, 'shutting down');
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(1), 10000).unref();
};

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
