export default defineNuxtConfig({
  compatibilityDate: '2025-01-01',
  devtools: { enabled: true },
  modules: ['@pinia/nuxt'],
  runtimeConfig: {
    public: { apiBase: process.env.NUXT_API_BASE || 'http://localhost:8000' }
  }
})
