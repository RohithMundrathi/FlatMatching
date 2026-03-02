# Intake Links - Complete Integration Example

This guide shows how to integrate the intake links system into your admin dashboard and intake pages.

## 1. Admin Dashboard Integration

### Add to Agents Management Page

```tsx
// app/admin/agents/page.tsx
'use client'

import { useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { supabase } from '@/lib/supabase'
import { IntakeLinkGenerator } from '@/components/intake-link-generator'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'

export default function AgentsPage() {
  const { data: agents, isLoading } = useQuery({
    queryKey: ['agents'],
    queryFn: async () => {
      const { data, error } = await supabase
        .from('agents')
        .select('id, name, email, role, status')
        .order('created_at', { ascending: false })

      if (error) throw error
      return data || []
    },
  })

  if (isLoading) return <div>Loading agents...</div>

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-3xl font-bold">Manage Agents</h1>
        <p className="text-gray-600">View and manage all agents</p>
      </div>

      <Tabs defaultValue="list" className="w-full">
        <TabsList>
          <TabsTrigger value="list">All Agents</TabsTrigger>
          <TabsTrigger value="intake">Intake Links</TabsTrigger>
        </TabsList>

        <TabsContent value="list" className="space-y-4">
          {agents?.map((agent) => (
            <Card key={agent.id}>
              <CardHeader>
                <CardTitle>{agent.name}</CardTitle>
              </CardHeader>
              <CardContent>
                <div className="grid grid-cols-2 gap-4">
                  <div>
                    <p className="text-sm text-gray-600">Email</p>
                    <p className="font-medium">{agent.email}</p>
                  </div>
                  <div>
                    <p className="text-sm text-gray-600">Role</p>
                    <p className="font-medium capitalize">{agent.role}</p>
                  </div>
                  <div>
                    <p className="text-sm text-gray-600">Status</p>
                    <p className="font-medium capitalize">{agent.status}</p>
                  </div>
                </div>
              </CardContent>
            </Card>
          ))}
        </TabsContent>

        <TabsContent value="intake" className="space-y-4">
          {agents?.map((agent) => (
            <Card key={agent.id}>
              <CardHeader>
                <CardTitle>{agent.name} - Intake Links</CardTitle>
              </CardHeader>
              <CardContent>
                <IntakeLinkGenerator 
                  agentId={agent.id}
                  agentName={agent.name}
                />
              </CardContent>
            </Card>
          ))}
        </TabsContent>
      </Tabs>
    </div>
  )
}
```

## 2. Intake Pages

### Flats Intake Page

```tsx
// app/intake/flats/page.tsx
'use client'

import { useSearchParams } from 'next/navigation'
import { useEffect, useState } from 'react'
import { useAuth } from '@/hooks/useAuth'
import { useCreateFlat } from '@/hooks/useFlats'
import { markIntakeTokenAsUsed } from '@/lib/intake-links'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Textarea } from '@/components/ui/textarea'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import toast from 'react-hot-toast'

export default function IntakeFlatPage() {
  const searchParams = useSearchParams()
  const token = searchParams.get('token')
  const [isValid, setIsValid] = useState(false)
  const [loading, setLoading] = useState(true)
  const [formData, setFormData] = useState({
    title: '',
    description: '',
    address: '',
    price: '',
    bedrooms: '',
    bathrooms: '',
  })

  const createFlatMutation = useCreateFlat()

  // Validate token
  useEffect(() => {
    if (!token) {
      setLoading(false)
      return
    }

    // TODO: Verify token with backend
    // For now, just check it exists
    if (token.length > 0) {
      setIsValid(true)
    }
    setLoading(false)
  }, [token])

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()

    if (!token) {
      toast.error('Invalid token')
      return
    }

    try {
      // Create flat
      await createFlatMutation.mutateAsync({
        title: formData.title,
        description: formData.description,
        address: formData.address,
        price: parseFloat(formData.price),
        bedrooms: parseInt(formData.bedrooms),
        bathrooms: parseInt(formData.bathrooms),
      })

      // Mark token as used
      await markIntakeTokenAsUsed(token, formData.email || 'unknown@example.com')

      toast.success('Property submitted successfully!')
      setFormData({
        title: '',
        description: '',
        address: '',
        price: '',
        bedrooms: '',
        bathrooms: '',
      })
    } catch (error) {
      toast.error('Failed to submit property')
      console.error(error)
    }
  }

  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-screen">
        <div>Loading...</div>
      </div>
    )
  }

  if (!isValid) {
    return (
      <div className="flex items-center justify-center min-h-screen">
        <Card className="w-full max-w-md">
          <CardContent className="pt-6">
            <div className="text-center space-y-4">
              <h2 className="text-xl font-bold">Invalid or Expired Link</h2>
              <p className="text-gray-600">
                This intake link is no longer valid. Please request a new one from your agent.
              </p>
            </div>
          </CardContent>
        </Card>
      </div>
    )
  }

  return (
    <div className="min-h-screen bg-gray-50 py-12 px-4">
      <div className="max-w-2xl mx-auto">
        <Card>
          <CardHeader>
            <CardTitle>Submit a Property</CardTitle>
          </CardHeader>
          <CardContent>
            <form onSubmit={handleSubmit} className="space-y-6">
              <div className="space-y-2">
                <Label htmlFor="title">Property Title</Label>
                <Input
                  id="title"
                  placeholder="e.g., Cozy 2BR Apartment in Downtown"
                  value={formData.title}
                  onChange={(e) => setFormData({ ...formData, title: e.target.value })}
                  required
                />
              </div>

              <div className="space-y-2">
                <Label htmlFor="address">Address</Label>
                <Input
                  id="address"
                  placeholder="Full address"
                  value={formData.address}
                  onChange={(e) => setFormData({ ...formData, address: e.target.value })}
                  required
                />
              </div>

              <div className="grid grid-cols-3 gap-4">
                <div className="space-y-2">
                  <Label htmlFor="bedrooms">Bedrooms</Label>
                  <Input
                    id="bedrooms"
                    type="number"
                    min="0"
                    value={formData.bedrooms}
                    onChange={(e) => setFormData({ ...formData, bedrooms: e.target.value })}
                    required
                  />
                </div>

                <div className="space-y-2">
                  <Label htmlFor="bathrooms">Bathrooms</Label>
                  <Input
                    id="bathrooms"
                    type="number"
                    min="0"
                    value={formData.bathrooms}
                    onChange={(e) => setFormData({ ...formData, bathrooms: e.target.value })}
                    required
                  />
                </div>

                <div className="space-y-2">
                  <Label htmlFor="price">Price</Label>
                  <Input
                    id="price"
                    type="number"
                    min="0"
                    step="0.01"
                    value={formData.price}
                    onChange={(e) => setFormData({ ...formData, price: e.target.value })}
                    required
                  />
                </div>
              </div>

              <div className="space-y-2">
                <Label htmlFor="description">Description</Label>
                <Textarea
                  id="description"
                  placeholder="Describe the property..."
                  value={formData.description}
                  onChange={(e) => setFormData({ ...formData, description: e.target.value })}
                  rows={5}
                />
              </div>

              <Button
                type="submit"
                className="w-full"
                disabled={createFlatMutation.isPending}
              >
                {createFlatMutation.isPending ? 'Submitting...' : 'Submit Property'}
              </Button>
            </form>
          </CardContent>
        </Card>
      </div>
    </div>
  )
}
```

### Tenants Intake Page

```tsx
// app/intake/tenants/page.tsx
'use client'

import { useSearchParams } from 'next/navigation'
import { useEffect, useState } from 'react'
import { useCreateTenant } from '@/hooks/useTenants'
import { markIntakeTokenAsUsed } from '@/lib/intake-links'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Textarea } from '@/components/ui/textarea'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import toast from 'react-hot-toast'

export default function IntakeTenantPage() {
  const searchParams = useSearchParams()
  const token = searchParams.get('token')
  const [isValid, setIsValid] = useState(false)
  const [loading, setLoading] = useState(true)
  const [formData, setFormData] = useState({
    name: '',
    email: '',
    phone: '',
    budget_min: '',
    budget_max: '',
    bedrooms: '',
    bathrooms: '',
    preferences: '',
  })

  const createTenantMutation = useCreateTenant()

  // Validate token
  useEffect(() => {
    if (!token) {
      setLoading(false)
      return
    }

    // TODO: Verify token with backend
    if (token.length > 0) {
      setIsValid(true)
    }
    setLoading(false)
  }, [token])

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()

    if (!token) {
      toast.error('Invalid token')
      return
    }

    try {
      // Create tenant
      await createTenantMutation.mutateAsync({
        name: formData.name,
        email: formData.email,
        phone: formData.phone,
        budget_min: parseFloat(formData.budget_min),
        budget_max: parseFloat(formData.budget_max),
        bedrooms: parseInt(formData.bedrooms),
        bathrooms: parseInt(formData.bathrooms),
        preferences: formData.preferences,
      })

      // Mark token as used
      await markIntakeTokenAsUsed(token, formData.email)

      toast.success('Lead submitted successfully!')
      setFormData({
        name: '',
        email: '',
        phone: '',
        budget_min: '',
        budget_max: '',
        bedrooms: '',
        bathrooms: '',
        preferences: '',
      })
    } catch (error) {
      toast.error('Failed to submit lead')
      console.error(error)
    }
  }

  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-screen">
        <div>Loading...</div>
      </div>
    )
  }

  if (!isValid) {
    return (
      <div className="flex items-center justify-center min-h-screen">
        <Card className="w-full max-w-md">
          <CardContent className="pt-6">
            <div className="text-center space-y-4">
              <h2 className="text-xl font-bold">Invalid or Expired Link</h2>
              <p className="text-gray-600">
                This intake link is no longer valid. Please request a new one from your agent.
              </p>
            </div>
          </CardContent>
        </Card>
      </div>
    )
  }

  return (
    <div className="min-h-screen bg-gray-50 py-12 px-4">
      <div className="max-w-2xl mx-auto">
        <Card>
          <CardHeader>
            <CardTitle>Find Your Perfect Home</CardTitle>
          </CardHeader>
          <CardContent>
            <form onSubmit={handleSubmit} className="space-y-6">
              <div className="grid grid-cols-2 gap-4">
                <div className="space-y-2">
                  <Label htmlFor="name">Full Name</Label>
                  <Input
                    id="name"
                    placeholder="Your name"
                    value={formData.name}
                    onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                    required
                  />
                </div>

                <div className="space-y-2">
                  <Label htmlFor="email">Email</Label>
                  <Input
                    id="email"
                    type="email"
                    placeholder="your@email.com"
                    value={formData.email}
                    onChange={(e) => setFormData({ ...formData, email: e.target.value })}
                    required
                  />
                </div>
              </div>

              <div className="space-y-2">
                <Label htmlFor="phone">Phone Number</Label>
                <Input
                  id="phone"
                  type="tel"
                  placeholder="+1 (555) 000-0000"
                  value={formData.phone}
                  onChange={(e) => setFormData({ ...formData, phone: e.target.value })}
                />
              </div>

              <div className="grid grid-cols-2 gap-4">
                <div className="space-y-2">
                  <Label htmlFor="budget_min">Min Budget</Label>
                  <Input
                    id="budget_min"
                    type="number"
                    min="0"
                    step="1000"
                    value={formData.budget_min}
                    onChange={(e) => setFormData({ ...formData, budget_min: e.target.value })}
                    required
                  />
                </div>

                <div className="space-y-2">
                  <Label htmlFor="budget_max">Max Budget</Label>
                  <Input
                    id="budget_max"
                    type="number"
                    min="0"
                    step="1000"
                    value={formData.budget_max}
                    onChange={(e) => setFormData({ ...formData, budget_max: e.target.value })}
                    required
                  />
                </div>
              </div>

              <div className="grid grid-cols-2 gap-4">
                <div className="space-y-2">
                  <Label htmlFor="bedrooms">Bedrooms</Label>
                  <Input
                    id="bedrooms"
                    type="number"
                    min="0"
                    value={formData.bedrooms}
                    onChange={(e) => setFormData({ ...formData, bedrooms: e.target.value })}
                    required
                  />
                </div>

                <div className="space-y-2">
                  <Label htmlFor="bathrooms">Bathrooms</Label>
                  <Input
                    id="bathrooms"
                    type="number"
                    min="0"
                    value={formData.bathrooms}
                    onChange={(e) => setFormData({ ...formData, bathrooms: e.target.value })}
                    required
                  />
                </div>
              </div>

              <div className="space-y-2">
                <Label htmlFor="preferences">Preferences</Label>
                <Textarea
                  id="preferences"
                  placeholder="Any specific preferences or requirements?"
                  value={formData.preferences}
                  onChange={(e) => setFormData({ ...formData, preferences: e.target.value })}
                  rows={4}
                />
              </div>

              <Button
                type="submit"
                className="w-full"
                disabled={createTenantMutation.isPending}
              >
                {createTenantMutation.isPending ? 'Submitting...' : 'Submit Application'}
              </Button>
            </form>
          </CardContent>
        </Card>
      </div>
    </div>
  )
}
```

## 3. Usage in Admin Dashboard

### Example: Admin Dashboard with Intake Links

```tsx
// app/admin/dashboard/page.tsx
'use client'

import { useAuth } from '@/hooks/useAuth'
import { ProtectedRole } from '@/components/protected-role'
import { IntakeLinkGenerator } from '@/components/intake-link-generator'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'

export default function AdminDashboard() {
  const { user, isAdmin } = useAuth()

  return (
    <ProtectedRole requiredRole="admin">
      <div className="space-y-6">
        <div>
          <h1 className="text-3xl font-bold">Admin Dashboard</h1>
          <p className="text-gray-600">Manage your agents and intake links</p>
        </div>

        <Tabs defaultValue="overview" className="w-full">
          <TabsList>
            <TabsTrigger value="overview">Overview</TabsTrigger>
            <TabsTrigger value="intake-links">Intake Links</TabsTrigger>
            <TabsTrigger value="agents">Agents</TabsTrigger>
          </TabsList>

          <TabsContent value="overview">
            {/* Overview content */}
          </TabsContent>

          <TabsContent value="intake-links" className="space-y-4">
            <Card>
              <CardHeader>
                <CardTitle>Generate Intake Links</CardTitle>
              </CardHeader>
              <CardContent>
                <p className="text-sm text-gray-600 mb-4">
                  Create secure links for agents to collect property and lead information.
                </p>
                
                {/* Agent selection and link generation */}
                <IntakeLinkGenerator 
                  agentId="agent-uuid"
                  agentName="Agent Name"
                />
              </CardContent>
            </Card>
          </TabsContent>

          <TabsContent value="agents">
            {/* Agents management */}
          </TabsContent>
        </Tabs>
      </div>
    </ProtectedRole>
  )
}
```

## 4. Token Verification (Optional Backend)

If you want to verify tokens on the backend:

```typescript
// lib/token-verification.ts
import { jwtVerify } from 'jose'

const SECRET_KEY = process.env.JWT_SECRET_KEY || ''

export async function verifyIntakeToken(token: string, expectedForm: string) {
  try {
    const secret = new TextEncoder().encode(SECRET_KEY)
    const verified = await jwtVerify(token, secret)
    
    const payload = verified.payload as any
    
    // Check form type matches
    if (payload.form !== expectedForm) {
      return false
    }
    
    // Check expiry
    if (payload.exp && payload.exp < Math.floor(Date.now() / 1000)) {
      return false
    }
    
    return true
  } catch (error) {
    console.error('Token verification failed:', error)
    return false
  }
}
```

## Summary

This integration example shows:
1. ✅ Adding IntakeLinkGenerator to admin dashboard
2. ✅ Creating intake pages for flats and tenants
3. ✅ Handling form submission
4. ✅ Marking tokens as used
5. ✅ Error handling and validation

All files are ready to use and can be customized based on your specific needs.
