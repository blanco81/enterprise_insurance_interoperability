<script setup lang="ts">
const config = useRuntimeConfig()
const companies = ref<Array<{ id: string; name: string; tax_id?: string | null }>>([])
const companyName = ref('')
const errorMessage = ref('')
const loading = ref(false)

async function loadCompanies() {
  loading.value = true
  errorMessage.value = ''
  try {
    companies.value = await $fetch('/api/portfolio/companies', { baseURL: config.public.apiBase })
  } catch {
    errorMessage.value = 'No fue posible cargar las empresas. Comprueba que la API esté disponible.'
  } finally {
    loading.value = false
  }
}

async function addCompany() {
  if (!companyName.value.trim()) return
  try {
    await $fetch('/api/portfolio/companies', {
      baseURL: config.public.apiBase,
      method: 'POST',
      body: { name: companyName.value.trim() }
    })
    companyName.value = ''
    await loadCompanies()
  } catch {
    errorMessage.value = 'No fue posible registrar la empresa.'
  }
}

onMounted(loadCompanies)
</script>

<template>
  <main class="page">
    <h1>Inteligencia de cartera empresarial</h1>
    <p>Esqueleto inicial: empresas cliente de la correduría.</p>
    <form @submit.prevent="addCompany">
      <input v-model="companyName" placeholder="Nombre de la empresa" maxlength="250" />
      <button type="submit">Registrar empresa</button>
    </form>
    <p v-if="errorMessage" class="error">{{ errorMessage }}</p>
    <p v-if="loading">Cargando...</p>
    <ul>
      <li v-for="company in companies" :key="company.id">{{ company.name }}</li>
    </ul>
  </main>
</template>

<style scoped>
.page { max-width: 900px; margin: 3rem auto; padding: 0 1.5rem; font-family: sans-serif; }
form { display: flex; gap: .75rem; margin: 1.5rem 0; }
input { flex: 1; padding: .7rem; }
button { padding: .7rem 1rem; cursor: pointer; }
.error { color: #b42318; }
</style>
