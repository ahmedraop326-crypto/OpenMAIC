import type { NextConfig } from 'next';

import { PHASE_PRODUCTION_BUILD } from 'next/constants';



const nextConfig: NextConfig = {
  
  agentRules: false,
  
  output: 'standalone',
  
  logging: { incomingRequests: { ignore: [/^\/auth\/callback(?:[/?]|$)/] } },
  
  env: {
    
    INTERACTIVE_ASSET_BASE_URL:
      
      process.env.INTERACTIVE_ASSET_BASE_URL?.trim() || '/vendor/interactive',
    
  },
  
  outputFileTracingIncludes: {
    
    '/*': [
      
      'skills/pbl/*/SKILL.md',
      
      'lib/server/agent-runtime/import-pptx-worker.mjs',
      
      'skills/openmaic/**',
      
      'skills/agent-runtime/**',
      
      'skills/classroom/**',
      
      'node_modules/undici/**',
      
      'node_modules/.pnpm/@img+sharp-libvips-*/node_modules/@img/sharp-libvips-*/lib/**',
      
    ],
    
  },
  
  typescript: {
    
    tsconfigPath: process.env.NODE_ENV === 'production' ? 'tsconfig.build.json' : 'tsconfig.json',
    
  },
  
  transpilePackages: ['mathml2omml', 'pptxgenjs', '@openmaic/importer'],
  
  serverExternalPackages: [
    
    '@earendil-works/pi-ai',
    
    '@earendil-works/pi-agent-core',
    
    '@openmaic/generation',
    
    '@aws-sdk/client-s3',
    
    '@aws-sdk/s3-request-presigner',
    
    '@napi-rs/canvas',
    
  ],
  
  allowedDevOrigins: [
    
    'localhost',
    
    '127.0.0.1',
    
    ...(process.env.OPENMAIC_DEV_ORIGINS ?? '').split(',').map((origin) => origin.trim()).filter(Boolean),
    
  ],
  
  experimental: {
    
    cpus: 2,
    
    proxyClientMaxBodySize: '200mb',
    
  },
  
  async headers() {
    
    const extraAncestors = process.env.ALLOWED_FRAME_ANCESTORS?.trim();
    
    const frameAncestors = extraAncestors ? `'self' ${extraAncestors}` : "'self'";
    
    return [
      
      {
        
        source: '/vendor/interactive/:path*',
        
        headers: [
          
          { key: 'Access-Control-Allow-Origin', value: '*' },
          
          { key: 'Cache-Control', value: 'public, max-age=31536000, immutable' },
          
        ],
        
      },
      
      {
        
        source: '/(.*)',
        
        headers: [
          
          ...(!extraAncestors ? [{ key: 'X-Frame-Options', value: 'SAMEORIGIN' }] : []),
          
          { key: 'Content-Security-Policy', value: `frame-ancestors ${frameAncestors}` },
          
        ],
        
      },
      
      {
        
        source: '/logos/:path*',
        
        headers: [
          
          { key: 'Cache-Control', value: 'public, max-age=86400, stale-while-revalidate=604800' },
          
        ],
        
      },
      
    ];
    
  },
  
};



const PI_CHAT_FLAG_VALUES_STILL_ACCEPTED = new Set(['', 'true', '1']);



export default function config(phase: string): NextConfig {
  
  const piChatFlag = process.env.NEXT_PUBLIC_PI_CHAT_ENABLED;
  
  if (
    
    phase === PHASE_PRODUCTION_BUILD &&
    
    piChatFlag !== undefined &&
    
    !PI_CHAT_FLAG_VALUES_STILL_ACCEPTED.has(piChatFlag)
    
  ) {
    
    throw new Error(
      
      `NEXT_PUBLIC_PI_CHAT_ENABLED is set to ${JSON.stringify(piChatFlag)}, but the legacy ` +
      
        'director-graph classroom chat has been removed and this variable can no longer ' +
      
        'select it. Remove NEXT_PUBLIC_PI_CHAT_ENABLED, then select a model that supports ' +
      
        'tool calling for Classroom (Settings → Course Model Config, or the `classroom` ' +
      
        'slot in openmaic.yml and the `llm` slot it inherits from). For Gemini, use the ' +
      
        'native `google` preset. If the model configuration is managed by an administrator, ' +
      
        'ask them to make this change.',
      
    );
    
  }
  
  return nextConfig;
  
}





















































































