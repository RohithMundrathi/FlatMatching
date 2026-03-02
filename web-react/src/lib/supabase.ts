import { createClient } from '@supabase/supabase-js'

// Get Supabase credentials from environment variables
const supabaseUrl = import.meta.env.VITE_SUPABASE_URL as string
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY as string

// Validate environment variables
if (!supabaseUrl || !supabaseAnonKey) {
  const missingVars: string[] = []
  if (!supabaseUrl) missingVars.push('VITE_SUPABASE_URL')
  if (!supabaseAnonKey) missingVars.push('VITE_SUPABASE_ANON_KEY')
  
  throw new Error(
    `Missing required environment variables: ${missingVars.join(', ')}\n` +
    `Please create a .env file in the web-react folder with:\n` +
    `VITE_SUPABASE_URL=your-supabase-url\n` +
    `VITE_SUPABASE_ANON_KEY=your-anon-key\n` +
    `See .env.example for reference.`
  )
}

// Validate URL format
if (!supabaseUrl.startsWith('http://') && !supabaseUrl.startsWith('https://')) {
  throw new Error('VITE_SUPABASE_URL must be a valid HTTP/HTTPS URL')
}

// Create Supabase client
export const supabase = createClient(supabaseUrl, supabaseAnonKey, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true,
  },
})

export async function getCurrentAgentId(): Promise<string | null> {
  const { data: { user }, error } = await supabase.auth.getUser()
  if (error || !user) return null

  const email = user.email?.toLowerCase() || null
  const metaAgentId =
    (user.user_metadata as any)?.agent_id ||
    (user.app_metadata as any)?.agent_id

  // Candidate IDs to try in order
  const candidateIds = [metaAgentId, user.id].filter(Boolean) as string[]

  // Verify an agent row exists for one of the candidate IDs
  for (const candidateId of candidateIds) {
    const { data, error: agentError } = await supabase
      .from('agents')
      .select('id')
      .eq('id', candidateId)
      .maybeSingle()

    if (agentError) {
      // For RLS/permission errors, surface a warning but continue trying fallbacks
      console.warn('Error checking agent record', agentError)
      continue
    }

    if (data?.id) {
      // If metadata was missing but the user.id matched, log guidance
      if (!metaAgentId && candidateId === user.id) {
        console.warn(
          'agent_id missing in user metadata; using Supabase user id because an agent row exists. ' +
          'Add agent_id to user/app metadata for consistent access control.'
        )
      }
      return candidateId
    }
  }

  // Fallback: try to find by email if allowed
  if (email) {
    const { data, error: emailLookupError } = await supabase
      .from('agents')
      .select('id')
      .eq('email', email)
      .maybeSingle()

    if (emailLookupError) {
      console.warn('Error checking agent by email', emailLookupError)
    } else if (data?.id) {
      console.warn(
        'agent_id missing; using agent matched by email. ' +
        'Add agent_id to user/app metadata for consistent access control.'
      )
      return data.id
    }
  }

  console.warn(
    'No agent record found for this user. Ensure an agent exists and agent_id is set in user/app metadata.'
  )
  return null
}

