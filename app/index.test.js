/**
 * Tests for GitLab Auto DevOps Demo Application
 * These tests will be automatically run by Auto DevOps test stage
 */

const request = require('supertest');
const app = require('./index');

describe('GitLab Auto DevOps Demo API', () => {

  describe('Health Endpoints', () => {
    test('GET /health returns healthy status', async () => {
      const response = await request(app)
        .get('/health')
        .expect('Content-Type', /json/)
        .expect(200);

      expect(response.body).toHaveProperty('status', 'healthy');
      expect(response.body).toHaveProperty('timestamp');
      expect(response.body).toHaveProperty('uptime');
    });

    test('GET /ready returns ready status', async () => {
      const response = await request(app)
        .get('/ready')
        .expect('Content-Type', /json/)
        .expect(200);

      expect(response.body).toHaveProperty('status', 'ready');
      expect(response.body).toHaveProperty('timestamp');
    });
  });

  describe('Main Endpoints', () => {
    test('GET / returns welcome message', async () => {
      const response = await request(app)
        .get('/')
        .expect('Content-Type', /json/)
        .expect(200);

      expect(response.body).toHaveProperty('message');
      expect(response.body.message).toContain('GitLab Auto DevOps');
      expect(response.body).toHaveProperty('features');
      expect(Array.isArray(response.body.features)).toBe(true);
    });

    test('GET /api/status returns service status', async () => {
      const response = await request(app)
        .get('/api/status')
        .expect('Content-Type', /json/)
        .expect(200);

      expect(response.body).toHaveProperty('status', 'operational');
      expect(response.body).toHaveProperty('services');
      expect(response.body.services).toHaveProperty('api', 'online');
    });

    test('GET /api/devops returns pipeline info', async () => {
      const response = await request(app)
        .get('/api/devops')
        .expect('Content-Type', /json/)
        .expect(200);

      expect(response.body).toHaveProperty('pipeline', 'Auto DevOps');
      expect(response.body).toHaveProperty('stages');
      expect(response.body).toHaveProperty('variables');
      expect(response.body.stages.length).toBeGreaterThan(0);
    });
  });

  describe('Error Handling', () => {
    test('GET /nonexistent returns 404', async () => {
      const response = await request(app)
        .get('/nonexistent')
        .expect('Content-Type', /json/)
        .expect(404);

      expect(response.body).toHaveProperty('error', 'Not Found');
    });
  });
});
