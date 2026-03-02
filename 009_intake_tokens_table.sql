-- Create intake_tokens table for tracking generated intake links
CREATE TABLE IF NOT EXISTS intake_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  token_id UUID NOT NULL UNIQUE,
  agent_id UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  form_type TEXT NOT NULL CHECK (form_type IN ('flats', 'tenants')),
  generated_by UUID NOT NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'used', 'revoked')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  used_at TIMESTAMP WITH TIME ZONE,
  used_by_email TEXT,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for common queries
CREATE INDEX idx_intake_tokens_agent_id ON intake_tokens(agent_id);
CREATE INDEX idx_intake_tokens_token_id ON intake_tokens(token_id);
CREATE INDEX idx_intake_tokens_expires_at ON intake_tokens(expires_at);
CREATE INDEX idx_intake_tokens_status ON intake_tokens(status);
CREATE INDEX idx_intake_tokens_generated_by ON intake_tokens(generated_by);

-- Enable RLS
ALTER TABLE intake_tokens ENABLE ROW LEVEL SECURITY;

-- RLS Policy: Admins can view all intake tokens
CREATE POLICY "Admins can view all intake tokens"
  ON intake_tokens FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM agents
      WHERE agents.id = auth.uid()
      AND agents.role = 'admin'
    )
  );

-- RLS Policy: Agents can view their own intake tokens
CREATE POLICY "Agents can view their own intake tokens"
  ON intake_tokens FOR SELECT
  USING (
    agent_id = (
      SELECT id FROM agents WHERE id = auth.uid()
    )
  );

-- RLS Policy: Only admins can insert intake tokens
CREATE POLICY "Only admins can insert intake tokens"
  ON intake_tokens FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM agents
      WHERE agents.id = auth.uid()
      AND agents.role = 'admin'
    )
  );

-- RLS Policy: Only admins can update intake tokens
CREATE POLICY "Only admins can update intake tokens"
  ON intake_tokens FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM agents
      WHERE agents.id = auth.uid()
      AND agents.role = 'admin'
    )
  );

-- RLS Policy: Only admins can delete intake tokens
CREATE POLICY "Only admins can delete intake tokens"
  ON intake_tokens FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM agents
      WHERE agents.id = auth.uid()
      AND agents.role = 'admin'
    )
  );

-- Create function to auto-update updated_at
CREATE OR REPLACE FUNCTION update_intake_tokens_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for updated_at
CREATE TRIGGER intake_tokens_updated_at_trigger
BEFORE UPDATE ON intake_tokens
FOR EACH ROW
EXECUTE FUNCTION update_intake_tokens_updated_at();
