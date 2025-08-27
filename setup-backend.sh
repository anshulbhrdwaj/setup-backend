#!/bin/bash

# Backend Project Setup Script
# Sets up a complete Node.js backend project with TypeScript, ESLint, Prettier, Husky, Express, and Prisma

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Get project name
if [ -z "$1" ]; then
    echo -e "${YELLOW}Usage: $0 <project-name>${NC}"
    read -p "Enter project name: " PROJECT_NAME
else
    PROJECT_NAME=$1
fi

if [ -z "$PROJECT_NAME" ]; then
    print_error "Project name is required"
    exit 1
fi

print_status "Setting up backend project: $PROJECT_NAME"

# Create project directory
mkdir -p "$PROJECT_NAME"
cd "$PROJECT_NAME"
mkdir -p "frontend" "admin" "backend"
cd "backend"

# Check if nvm is installed
if ! command -v nvm &> /dev/null; then
    print_warning "NVM not found. Installing NVM..."
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.4/install.sh | bash
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
fi

# Source nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

# Install and use latest LTS Node.js
print_status "Installing latest LTS Node.js..."
nvm install --lts
nvm use --lts
nvm alias default node

# Create .nvmrc file
node --version > .nvmrc
print_success "Created .nvmrc with Node $(cat .nvmrc)"

# Initialize npm project
print_status "Initializing npm project..."
npm init -y

# Update package.json with project details (fixed syntax)
print_status "Updating package.json with project configuration..."

# Metadata
npm pkg set name=${PROJECT_NAME}-backend
npm pkg set description="Backend API server built with Node.js, TypeScript, Express, and Prisma"
npm pkg set version="1.0.0"
npm pkg set main="dist/server.js"

# Scripts
npm pkg set scripts.dev="nodemon src/server.ts"
npm pkg set scripts.build="tsc"
npm pkg set scripts.start="node dist/server.js"
npm pkg set scripts.lint="eslint \"src/**/*.ts\""
npm pkg set scripts['lint:fix']="eslint \"src/**/*.ts\" --fix"
npm pkg set scripts.format="prettier --write \"src/**/*.ts\""
npm pkg set scripts['format:check']="prettier --check \"src/**/*.ts\""
npm pkg set scripts['type-check']="tsc --noEmit"
npm pkg set scripts.prepare="husky install"
npm pkg set scripts['db:generate']="prisma generate"
npm pkg set scripts['db:push']="prisma db push"
npm pkg set scripts['db:migrate']="prisma migrate dev"
npm pkg set scripts['db:studio']="prisma studio"
npm pkg set scripts['db:seed']="tsx prisma/seed.ts"
npm pkg set scripts['keys:generate']="node scripts/generateKeys.mjs"
npm pkg set scripts['keys:jwks']="node scripts/publicPemToJwks.mjs"
npm pkg set scripts['keys:setup']="npm run keys:generate && npm run keys:jwks"

# Keywords: clear existing then append
# Keywords (force overwrite safely as an array)
# 1. Remove any existing keywords field
npm pkg delete keywords || true

# 2. Append each keyword individually
npm pkg set "keywords[]=nodejs" "keywords[]=typescript" "keywords[]=express" "keywords[]=backend" "keywords[]=prisma"

# Author and license
npm pkg set author="lonewolf"
npm pkg set license="MIT"

print_status "package.json successfully updated."

# Install dependencies
print_status "Installing production dependencies..."
npm install express winston cors helmet dotenv moment http-errors @prisma/client

# Install development dependencies
print_status "Installing development dependencies..."
npm install -D \
    typescript \
    @types/node \
    @types/express \
    @types/cors \
    @types/http-errors \
    nodemon \
    ts-node \
    tsx \
    eslint \
    @typescript-eslint/parser \
    @typescript-eslint/eslint-plugin \
    prettier \
    eslint-config-prettier \
    eslint-plugin-prettier \
    husky \
    lint-staged \
    prisma \
    rsa-pem-to-jwk

# Create TypeScript configuration with enhanced paths
print_status "Creating TypeScript configuration..."
cat > tsconfig.json << 'EOF'
{
  "compilerOptions": {
    "target": "ES2020",
    "module": "commonjs",
    "lib": ["ES2020"],
    "outDir": "./dist",
    "rootDir": "./src",
    "baseUrl": "./",
    "paths": {
      "@/*": ["*"],
      "@/controllers/*": ["src/controllers/*"],
      "@/middleware/*": ["src/middleware/*"],
      "@/routes/*": ["src/routes/*"],
      "@/services/*": ["src/services/*"],
      "@/utils/*": ["src/utils/*"],
      "@/types/*": ["src/types/*"],
      "@/lib/*": ["src/lib/*"]
    },
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "resolveJsonModule": true,
    "declaration": true,
    "declarationMap": true,
    "sourceMap": true,
    "removeComments": true,
    "noImplicitAny": true,
    "strictNullChecks": true,
    "strictFunctionTypes": true,
    "noImplicitThis": true,
    "noImplicitReturns": true,
    "noFallthroughCasesInSwitch": true,
    "noUncheckedIndexedAccess": true,
    "noImplicitOverride": true,
    "exactOptionalPropertyTypes": true
  },
  "include": ["src/**/*", "prisma/seed.ts"],
  "exclude": ["node_modules", "dist", "**/*.test.ts", "**/*.spec.ts"]
}
EOF

# Create ESLint configuration
print_status "Creating ESLint configuration..."
cat > .eslintrc.js << 'EOF'
module.exports = {
  parser: '@typescript-eslint/parser',
  parserOptions: {
    ecmaVersion: 2020,
    sourceType: 'module',
    project: './tsconfig.json',
  },
  plugins: ['@typescript-eslint'],
  extends: [
    'eslint:recommended',
    '@typescript-eslint/recommended',
    '@typescript-eslint/recommended-requiring-type-checking',
    'prettier',
  ],
  rules: {
    '@typescript-eslint/no-unused-vars': ['error', { argsIgnorePattern: '^_' }],
    '@typescript-eslint/explicit-function-return-type': 'warn',
    '@typescript-eslint/no-explicit-any': 'warn',
    '@typescript-eslint/no-non-null-assertion': 'warn',
    'prefer-const': 'error',
    'no-var': 'error',
  },
  env: {
    node: true,
    es2020: true,
  },
};
EOF

# Create Prettier configuration
print_status "Creating Prettier configuration..."
cat > .prettierrc << 'EOF'
{
  "semi": true,
  "trailingComma": "es5",
  "singleQuote": true,
  "printWidth": 100,
  "tabWidth": 2,
  "useTabs": false,
  "bracketSpacing": true,
  "arrowParens": "avoid"
}
EOF

# Create .prettierignore
cat > .prettierignore << 'EOF'
node_modules
dist
*.log
.env
EOF

# Create .eslintignore
cat > .eslintignore << 'EOF'
node_modules
dist
*.js
*.d.ts
EOF

# Initialize Husky (v9+ way)
print_status "Setting up Husky..."
npx husky init > /dev/null

# Overwrite pre-commit hook with lint-staged
echo "npx lint-staged" > .husky/pre-commit
chmod +x .husky/pre-commit

# Create lint-staged configuration
npm pkg set "lint-staged.*.{ts,tsx}[0]=eslint --fix"
npm pkg set "lint-staged.*.{ts,tsx}[1]=prettier --write"
npm pkg set "lint-staged.*.{json,md}[0]=prettier --write"

# Create project structure
print_status "Creating project structure..."
mkdir -p src/{controllers,middleware,routes,services,utils,types,lib}
mkdir -p logs prisma scripts certs public/.well-known

# Initialize Prisma
print_status "Setting up Prisma..."
if [ ! -f "prisma/schema.prisma" ]; then
  rm -rf prisma # optional safeguard if it's an empty folder
  npx prisma init
else
  print_status "Prisma already initialized. Skipping..."
fi


print_status "Setting up utilities..."
# Create config file with project name substitution
cat > src/utils/config.ts << EOF
import { config } from "dotenv";
import path from "path";

config({
  path: path.resolve(
    __dirname,
    \`@/.env.\${process.env.NODE_ENV || "development"}\`,
  ),
});

const {
  PORT,
  NODE_ENV,
  DATABASE_URL,
  JWT_REFRESH_TOKEN_SECRET,
  JWKS_URI,
  DOMAIN,
  FRONTEND_URL,
  ADMIN_FRONTEND_URL,
  CORS_ORIGIN,
  BACKEND_URL,
} = process.env;

export const Config = {
  PORT: PORT || 8000,
  NODE_ENV: NODE_ENV || "development",
  DATABASE_URL,
  JWT_REFRESH_TOKEN_SECRET,
  JWKS_URI: JWKS_URI,
  DOMAIN,
  FRONTEND_URL,
  ADMIN_FRONTEND_URL,
  CORS_ORIGIN,
  BACKEND_URL,
};
EOF

# Create Winston logger with project name
cat > src/utils/logger.ts << EOF
import winston from "winston";
import { Config } from "./config";
import moment from "moment";

const { NODE_ENV } = Config;
const isProduction = NODE_ENV === "production";

const { File, Console } = winston.transports;
const { label, timestamp, printf, json, combine } = winston.format;

// Format for logs
const messageFormat = printf((info) => {
  const { level, message, timestamp, label, serviceName, ...meta } = info;
  const time = moment(timestamp as string)?.format("Do MMMM YYYY, h:mm:ss a");

  const metaString = Object.keys(meta).length
    ? \`--> \${JSON.stringify(meta)}\`
    : "";

  return \`\${time} \${label as string} \${serviceName as string} \${level}: \${message as string} \${metaString}\`;
});

// Create custom format
const customFormat = combine(
  label({ label: "🔔" }),
  timestamp(),
  json(),
  messageFormat,
);

// Create logger
const logger = winston.createLogger({
  level: "silly",
  defaultMeta: {
    serviceName: "${PROJECT_NAME} Backend Service",
  },
  format: customFormat,
  transports: [
    new File({
      level: "error",
      dirname: "logs",
      filename: "errors.log",
      silent: !isProduction,
    }),
    new File({
      level: "info",
      dirname: "logs",
      filename: "combined.log",
      silent: !isProduction,
    }),
    new Console({
      level: "info",
    }),
  ],
});

export default logger;
EOF

# Create constants file
cat > src/utils/constants.ts << 'EOF'
export const STATUS_CODES = {
  SUCCESS: {
    OK: 200,
    CREATED: 201,
    NO_CONTENT: 204,
  },
  CLIENT_ERROR: {
    BAD_REQUEST: 400,
    UNAUTHORIZED: 401,
    FORBIDDEN: 403,
    NOT_FOUND: 404,
    CONFLICT: 409,
    UNPROCESSABLE_ENTITY: 422,
  },
  SERVER_ERROR: {
    INTERNAL_SERVER_ERROR: 500,
    NOT_IMPLEMENTED: 501,
    BAD_GATEWAY: 502,
    SERVICE_UNAVAILABLE: 503,
  },
};

export const PAGINATION = {
  DEFAULT_PAGE: 1,
  DEFAULT_LIMIT: 10,
  MAX_LIMIT: 100,
};
EOF

# Create Response file
cat > src/utils/response.ts << 'EOF'
/* eslint-disable @typescript-eslint/no-unsafe-assignment */
/* eslint-disable @typescript-eslint/no-explicit-any */
import { Response } from "express";
import { STATUS_CODES, PAGINATION } from "./constants";
import { IQueryRequest } from "../types";

interface PaginationData {
  page: number;
  limit: number;
  totalItems: number;
  totalPages: number;
  hasNextPage: boolean;
  hasPrevPage: boolean;
}

// Basic success response
export const successResponse = (
  res: Response,
  statusCode = STATUS_CODES.SUCCESS.OK,
  message: string,
  key: string | null = null,
  data: any = {},
) => {
  return res.status(statusCode).json({
    success: true,
    message,
    ...(key && { [key]: data }),
    errors: null,
    timestamp: new Date().toISOString(),
  });
};

// Basic error response
export const errorResponse = (
  res: Response,
  statusCode = STATUS_CODES.SERVER_ERROR.INTERNAL_SERVER_ERROR,
  message: string,
  errors = {},
) => {
  return res.status(statusCode).json({
    success: false,
    message,
    data: null,
    errors,
    timestamp: new Date().toISOString(),
  });
};

// Paginated response
export const paginatedResponse = (
  res: Response,
  statusCode = STATUS_CODES.SUCCESS.OK,
  message: string,
  key: string | null = null,
  data: any[],
  page: number,
  limit: number,
  totalItems: number,
) => {
  const totalPages = Math.ceil(totalItems / limit);
  const hasNextPage = page < totalPages;
  const hasPrevPage = page > 1;

  const pagination: PaginationData = {
    page,
    limit,
    totalItems,
    totalPages,
    hasNextPage,
    hasPrevPage,
  };

  return res.status(statusCode).json({
    success: true,
    message,
    ...(key && { [key]: data }),
    pagination,
    errors: null,
    timestamp: new Date().toISOString(),
  });
};

// Parse pagination from query
export const parsePaginationQuery = (query: IQueryRequest["query"]) => {
  const page = Math.max(PAGINATION.DEFAULT_PAGE, parseInt(query.page as string) || PAGINATION.DEFAULT_PAGE);
  const limit = Math.min(
    PAGINATION.MAX_LIMIT,
    Math.max(1, parseInt(query.limit as string) || PAGINATION.DEFAULT_LIMIT),
  );
  const skip = (page - 1) * limit;

  return { page, limit, skip };
};

// Common response helpers
export const notFoundResponse = (
  res: Response,
  message = "Resource not found",
) => {
  return errorResponse(res, STATUS_CODES.CLIENT_ERROR.NOT_FOUND, message);
};

export const validationErrorResponse = (
  res: Response,
  message = "Validation failed",
  errors = {},
) => {
  return errorResponse(
    res,
    STATUS_CODES.CLIENT_ERROR.BAD_REQUEST,
    message,
    errors,
  );
};

export const conflictResponse = (
  res: Response,
  message = "Resource already exists",
) => {
  return errorResponse(res, STATUS_CODES.CLIENT_ERROR.CONFLICT, message);
};

export const unauthorizedResponse = (
  res: Response,
  message = "Unauthorized access",
) => {
  return errorResponse(res, STATUS_CODES.CLIENT_ERROR.UNAUTHORIZED, message);
};

export const forbiddenResponse = (
  res: Response,
  message = "Access forbidden",
) => {
  return errorResponse(res, STATUS_CODES.CLIENT_ERROR.FORBIDDEN, message);
};
EOF

# Create wrapper for async functions
cat > src/utils/wrapper.ts << 'EOF'
import { NextFunction, Request, Response, RequestHandler } from "express";
import createHttpError from "http-errors";
import { STATUS_CODES } from "./constants";

export default function asyncHandler(request: RequestHandler) {
  return (req: Request, res: Response, next: NextFunction) => {
    Promise.resolve(request(req, res, next)).catch((error) => {
      if (error instanceof Error) {
        next(
          createHttpError(
            STATUS_CODES.SERVER_ERROR.INTERNAL_SERVER_ERROR,
            error.message,
          ),
        );
      }
      return next(
        createHttpError(
          STATUS_CODES.SERVER_ERROR.INTERNAL_SERVER_ERROR,
          "Internal Server Error",
        ),
      );
    });
  };
}
EOF

# Create utils index file
cat > src/utils/index.ts << 'EOF'
export { Config } from "./config";
export { default as logger } from "./logger";
export { default as asyncHandler } from "./wrapper";
export * from "./constants";
export * from "./response";
EOF

# Create database connection
cat > src/lib/db.ts << 'EOF'
import { PrismaClient } from "@prisma/client";
import logger from "../utils/logger";

const globalForPrisma = globalThis as unknown as {
  prisma: PrismaClient | undefined;
};

export const db =
  globalForPrisma.prisma ??
  new PrismaClient({
    log: ["query", "error", "warn"],
  });

if (process.env.NODE_ENV !== "production") globalForPrisma.prisma = db;

// Handle graceful shutdown
process.on("beforeExit", async () => {
  logger.info("Disconnecting from database...");
  await db.$disconnect();
});

process.on("SIGINT", async () => {
  logger.info("Received SIGINT, disconnecting from database...");
  await db.$disconnect();
  process.exit(0);
});

process.on("SIGTERM", async () => {
  logger.info("Received SIGTERM, disconnecting from database...");
  await db.$disconnect();
  process.exit(0);
});
EOF

print_status "Setting up types..."

cat > src/types/index.ts << 'EOF'
export interface IError {
  type: string;
  message: string;
  path: string;
  location: string;
}

export enum ValidateType {
  body = "body",
  query = "query",
  params = "params",
  headers = "headers",
  cookies = "cookies",
}

export * from "./query";
export * from "./auth.types";
EOF

cat > src/types/query.ts << 'EOF'
import { Request } from "express";
import { ParsedQs } from "qs";
import { IAuthUserRequest } from "./auth.types";

type QueryParams = ParsedQs & {
  sortOrder?: "asc" | "desc";
  sortBy?: string;
  search?: string;
  page?: string;
  limit?: string;
  status?: string;
  startDate?: string;
  endDate?: string;
};

export interface IQueryRequest extends Request {
  query: QueryParams;
}

export interface IAuthQueryRequest extends IAuthUserRequest {
  query: QueryParams;
}
EOF

cat > src/types/auth.types.ts << 'EOF'
import { Request } from "express";

export interface IAuthUserRequest extends Request {
  auth: {
    sub: string;
    role: string;
    id: string;
    tenantIds?: string[];
  };
}
EOF

print_status "Setting up the server..."
# Create basic server
cat > src/server.ts << 'EOF'
import { Config } from "./utils/config";
import app from "./app";
import logger from "./utils/logger";
import { db } from "./lib/db";

async function startServer() {
  try {
    // Test database connection
    await db.$connect();
    logger.info("Database connected successfully");
    
    app.listen(Config.PORT, () => {
      logger.info(`✅ Server started on port ${Config.PORT}`);
      logger.info(`🏥 Health check: http://localhost:${Config.PORT}/health`);
      logger.info(`🔗 API: http://localhost:${Config.PORT}/api`);
      logger.info(`🔐 JWKS: http://localhost:${Config.PORT}/.well-known/jwks.json`);
    });
  } catch (error) {
    logger.error(
      `❌ Failed to Start the Server because of Error: ${error as string}`,
    );
    process.exit(1);
  }
}

startServer();
EOF

cat > src/app.ts << 'EOF'
import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import dotenv from 'dotenv';
import path from 'path';
import { Config } from './utils';
import logger from './utils/logger';
import { errorHandler } from './middleware/errorHandler';
import { requestLogger } from './middleware/requestLogger';

// Load environment variables
dotenv.config();

const app = express();

// Security middleware
app.use(helmet());
app.use(
  cors({
    origin: [
      Config.ADMIN_FRONTEND_URL!,
      Config.FRONTEND_URL!,
      Config.BACKEND_URL!,
    ].filter(Boolean),
    credentials: true,
  }),
);

// Body parsing middleware
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// Serve static files for JWKS
app.use('/.well-known', express.static(path.join(__dirname, '@/public/.well-known')));

// Request logging
app.use(requestLogger);

// Health check endpoint
app.get('/health', (req, res) => {
  successResponse(res, 200, 'Health check successful', null, {
    uptime: process.uptime(),
    environment: Config.NODE_ENV,
  });
});

// API routes
app.get('/api', (req, res) => {
  successResponse(res, 200, 'API route', null, {
    uptime: process.uptime(),
    environment: Config.NODE_ENV,
  });
});

// Error handling middleware (should be last)
app.use(errorHandler);

export default app;
EOF

# Create error handler middleware
cat > src/middleware/errorHandler.ts << 'EOF'
import { Request, Response, NextFunction } from 'express';
import logger from '../utils/logger';

export interface CustomError extends Error {
  statusCode?: number;
}

export const errorHandler = (
  err: CustomError,
  req: Request,
  res: Response,
  next: NextFunction
): void => {
  const statusCode = err.statusCode || 500;
  const message = err.message || 'Internal Server Error';

  logger.error('Error occurred:', {
    error: err.message,
    stack: err.stack,
    url: req.url,
    method: req.method,
    ip: req.ip,
    statusCode,
  });

  res.status(statusCode).json({
    success: false,
    error: {
      message,
      ...(process.env.NODE_ENV === 'development' && { stack: err.stack }),
    },
    timestamp: new Date().toISOString(),
  });
};
EOF

# Create request logger middleware
cat > src/middleware/requestLogger.ts << 'EOF'
import { Request, Response, NextFunction } from 'express';
import logger from '../utils/logger';

export const requestLogger = (req: Request, res: Response, next: NextFunction): void => {
  const start = Date.now();

  res.on('finish', () => {
    const duration = Date.now() - start;
    const logData = {
      method: req.method,
      url: req.url,
      statusCode: res.statusCode,
      duration: `${duration}ms`,
      ip: req.ip,
      userAgent: req.get('User-Agent'),
    };

    if (res.statusCode >= 400) {
      logger.warn('Request completed with error', logData);
    } else {
      logger.info('Request completed', logData);
    }
  });

  next();
};
EOF

# Create scripts for RSA key generation
print_status "Creating RSA key generation scripts..."
cat > scripts/generateKeys.mjs << 'EOF'
import crypto from "crypto";
import fs from "fs";
import path from "path";

// Ensure certs directory exists
const certsDir = path.resolve("certs");
if (!fs.existsSync(certsDir)) {
  fs.mkdirSync(certsDir, { recursive: true });
}

console.log("🔐 Generating RSA key pair...");

// Generate RSA key pair
const { publicKey, privateKey } = crypto.generateKeyPairSync("rsa", {
  modulusLength: 2048,
  privateKeyEncoding: {
    type: "pkcs1",
    format: "pem",
  },
  publicKeyEncoding: {
    type: "pkcs1",
    format: "pem",
  },
});

// Save keys to files
const privateKeyPath = path.join(certsDir, "private.pem");
const publicKeyPath = path.join(certsDir, "public.pem");

fs.writeFileSync(privateKeyPath, privateKey);
fs.writeFileSync(publicKeyPath, publicKey);

console.log("✅ RSA keys generated successfully:");
console.log(`   - Private key: ${privateKeyPath}`);
console.log(`   - Public key: ${publicKeyPath}`);
console.log("🔒 Keep your private key secure and never commit it to version control!");
EOF

cat > scripts/publicPemToJwks.mjs << 'EOF'
import fs from "fs";
import rsaPemToJwk from "rsa-pem-to-jwk";
import path from "path";

console.log("🔧 Converting public key to JWKS format...");

try {
  // Read the public key
  const publicKeyPath = path.resolve("certs/public.pem");
  if (!fs.existsSync(publicKeyPath)) {
    throw new Error("Public key not found. Please run 'npm run keys:generate' first.");
  }

  const publicKey = fs.readFileSync(publicKeyPath, "utf8");
  
  // Convert to JWK format
  const jwk = rsaPemToJwk(publicKey, { use: "sig", alg: "RS256" }, "public");
  
  // Add kid (key ID) for easier key rotation
  jwk.kid = "key-1";

  const jwks = { 
    keys: [jwk] 
  };

  // Ensure output directory exists
  const outputDir = path.resolve("public/.well-known");
  fs.mkdirSync(outputDir, { recursive: true });

  // Write JWKS file
  const jwksPath = path.join(outputDir, "jwks.json");
  fs.writeFileSync(jwksPath, JSON.stringify(jwks, null, 2));

  console.log("✅ JWKS file created successfully:");
  console.log(`   - JWKS file: ${jwksPath}`);
  console.log("🌐 Your JWKS endpoint will be available at: /.well-known/jwks.json");
  
} catch (error) {
  console.error("❌ Error creating JWKS file:", error.message);
  process.exit(1);
}
EOF

# Create Prisma schema
cat > prisma/schema.prisma << 'EOF'
// This is your Prisma schema file,
// learn more about it in the docs: https://pris.ly/d/prisma-schema

generator client {
  provider = "prisma-client-js"
}

datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
}

model User {
  id        String   @id @default(cuid())
  email     String   @unique
  name      String?
  role      Role     @default(USER)
  createdAt DateTime @default(now())
  updatedAt DateTime @updatedAt

  // Authentication tokens for secure sessions
  refreshTokens RefreshToken[]

  @@map("users")
}

model RefreshToken {
  id String @id @default(cuid())

  // Token ownership
  user   User   @relation(fields: [userId], references: [id], onDelete: Cascade)
  userId String

  // Token details
  deviceInfo String? // Device/browser information
  ipAddress  String? // IP address when token was created

  // Token lifecycle
  expiresAt DateTime // Token expiration timestamp
  updatedAt DateTime @updatedAt
  createdAt DateTime @default(now())

  @@map("refresh_tokens")
}


enum Role {
  USER
  ADMIN
}
EOF

# Create seed file
cat > prisma/seed.ts << 'EOF'
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function main() {
  console.log('🌱 Starting database seeding...');

  // Create sample users
  const users = await Promise.all([
    prisma.user.upsert({
      where: { email: 'admin@example.com' },
      update: {},
      create: {
        email: 'admin@example.com',
        name: 'Admin User',
        role: 'ADMIN',
      },
    }),
    prisma.user.upsert({
      where: { email: 'user@example.com' },
      update: {},
      create: {
        email: 'user@example.com',
        name: 'Regular User',
        role: 'USER',
      },
    }),
  ]);

  console.log('✅ Created users:', users.map(u => ({ id: u.id, email: u.email, role: u.role })));
  console.log('🎉 Database seeding completed!');
}

main()
  .then(async () => {
    await prisma.$disconnect();
  })
  .catch(async (e) => {
    console.error('❌ Error during seeding:', e);
    await prisma.$disconnect();
    process.exit(1);
  });
EOF

# Update environment file template
cat > .env.example << 'EOF'
NODE_ENV=development

# Server Configuration
PORT=8000
FRONTEND_URL=http://localhost:5173
ADMIN_FRONTEND_URL=http://localhost:5174
BACKEND_URL=http://localhost:8000
DOMAIN="localhost"

# Database
DATABASE_URL="postgresql://username:password@localhost:5432/$PROJECT_NAME"

# JWT Secrets
JWT_REFRESH_TOKEN_SECRET="your-super-secret-refresh-token"
JWKS_URI="http://localhost:8000/.well-known/jwks.json"

# CORS
CORS_ORIGIN=http://localhost:3000,http://localhost:5173,http://localhost:5174
EOF

# Copy to actual .env file
cp .env.example .env

# Create .gitignore
cat > .gitignore << 'EOF'
# Dependencies
node_modules/
npm-debug.log*
yarn-debug.log*
yarn-error.log*

# Runtime data
pids
*.pid
*.seed
*.pid.lock

# Coverage directory used by tools like istanbul
coverage/
*.lcov

# nyc test coverage
.nyc_output

# Grunt intermediate storage (https://gruntjs.com/creating-plugins#storing-task-files)
.grunt

# Bower dependency directory (https://bower.io/)
bower_components

# node-waf configuration
.lock-wscript

# Compiled binary addons (https://nodejs.org/api/addons.html)
build/Release

# Dependency directories
jspm_packages/

# TypeScript v1 declaration files
typings/

# TypeScript cache
*.tsbuildinfo

# Optional npm cache directory
.npm

# Optional REPL history
.node_repl_history

# Output of 'npm pack'
*.tgz

# Yarn Integrity file
.yarn-integrity

# dotenv environment variables file
.env
.env.test
.env.local
.env.production

# parcel-bundler cache (https://parceljs.org/)
.cache
.parcel-cache

# next.js build output
.next

# nuxt.js build output
.nuxt

# vuepress build output
.vuepress/dist

# Serverless directories
.serverless/

# FuseBox cache
.fusebox/

# DynamoDB Local files
.dynamodb/

# TernJS port file
.tern-port

# Build output
dist/

# Logs
logs/
*.log

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Prisma
prisma/migrations/

# Certificates and keys (SECURITY)
certs/
*.pem
*.key
*.crt

# JWKS public files (these will be generated)
public/.well-known/
EOF

# Create README with project name substitution
cat > README.md << EOF
# ${PROJECT_NAME} Backend

Backend API server built with Node.js, TypeScript, Express, and Prisma with JWT/JWKS authentication support.

## Features

- ✅ TypeScript for type safety with path aliases
- ✅ Express.js web framework
- ✅ Prisma ORM with PostgreSQL
- ✅ Winston for structured logging
- ✅ ESLint + Prettier for code quality
- ✅ Husky + lint-staged for git hooks
- ✅ Security middleware (Helmet, CORS)
- ✅ Error handling middleware
- ✅ Request logging middleware
- ✅ Environment configuration
- ✅ Health check endpoint
- ✅ Database seeding
- ✅ RSA key pair generation for JWT
- ✅ JWKS endpoint for public key distribution

## Prerequisites

- Node.js (LTS version recommended)
- PostgreSQL database
- npm or yarn

## Installation

1. Install dependencies:
   \`\`\`bash
   npm install
   \`\`\`

2. Copy environment file:
   \`\`\`bash
   cp .env.example .env
   \`\`\`

3. Update \`.env\` with your database connection and other configuration

4. Generate RSA keys for JWT authentication:
   \`\`\`bash
   npm run keys:setup
   \`\`\`

5. Generate Prisma client:
   \`\`\`bash
   npm run db:generate
   \`\`\`

6. Push database schema (for development):
   \`\`\`bash
   npm run db:push
   \`\`\`

   Or create and run migrations:
   \`\`\`bash
   npm run db:migrate
   \`\`\`

7. Seed the database (optional):
   \`\`\`bash
   npm run db:seed
   \`\`\`

## Development

Start the development server:
\`\`\`bash
npm run dev
\`\`\`

## Building

Build the project:
\`\`\`bash
npm run build
\`\`\`

Run the built application:
\`\`\`bash
npm start
\`\`\`

## Scripts

### Development
- \`npm run dev\` - Start development server with hot reload
- \`npm run build\` - Build the TypeScript project
- \`npm start\` - Start the production server

### Code Quality
- \`npm run lint\` - Run ESLint
- \`npm run lint:fix\` - Run ESLint with auto-fix
- \`npm run format\` - Format code with Prettier
- \`npm run format:check\` - Check code formatting
- \`npm run type-check\` - Run TypeScript type checking

### Database
- \`npm run db:generate\` - Generate Prisma client
- \`npm run db:push\` - Push schema changes to database (development)
- \`npm run db:migrate\` - Create and run database migrations
- \`npm run db:studio\` - Open Prisma Studio
- \`npm run db:seed\` - Seed database with sample data

### Security & Keys
- \`npm run keys:generate\` - Generate RSA key pair for JWT
- \`npm run keys:jwks\` - Convert public key to JWKS format
- \`npm run keys:setup\` - Complete key setup (generate + convert)

## API Endpoints

- \`GET /health\` - Health check endpoint
- \`GET /api\` - Welcome message
- \`GET /.well-known/jwks.json\` - JWKS endpoint for public keys

## Project Structure

\`\`\`
src/
├── controllers/     # Route controllers
├── middleware/      # Custom middleware
├── routes/         # Route definitions
├── services/       # Business logic services
├── utils/          # Utility functions and helpers
├── types/          # TypeScript type definitions
├── lib/            # External library configurations
├── app.ts          # Express app configuration
└── server.ts       # Server entry point

scripts/            # Build and utility scripts
├── generateKeys.mjs    # RSA key pair generation
└── publicPemToJwks.mjs # JWKS conversion

prisma/
├── schema.prisma   # Database schema
└── seed.ts         # Database seeding

certs/              # RSA keys (auto-generated, not in git)
├── private.pem     # Private key for signing JWTs
└── public.pem      # Public key for verification

public/
└── .well-known/
    └── jwks.json   # Public key in JWKS format
\`\`\`

## Path Aliases

The project uses TypeScript path aliases for cleaner imports:

- \`@/*\` - Root directory
- \`@/controllers/*\` - Controller modules
- \`@/middleware/*\` - Middleware modules
- \`@/routes/*\` - Route modules
- \`@/services/*\` - Service modules
- \`@/utils/*\` - Utility modules
- \`@/types/*\` - Type definitions
- \`@/lib/*\` - Library configurations

## Security Notes

⚠️ **Important Security Considerations:**

1. **Private Keys**: The \`certs/\` directory is excluded from git. Never commit private keys!
2. **Environment Variables**: Always use strong, unique secrets in production
3. **JWKS Endpoint**: The public key is automatically served at \`/.well-known/jwks.json\`
4. **Key Rotation**: Update the \`kid\` (key ID) in the JWKS when rotating keys

## Environment Variables

Copy \`.env.example\` to \`.env\` and configure:

- \`DATABASE_URL\`: PostgreSQL connection string
- \`JWT_REFRESH_TOKEN_SECRET\`: Secret for refresh tokens
- \`JWKS_URI\`: URI to your JWKS endpoint
- \`FRONTEND_URL\`, \`ADMIN_FRONTEND_URL\`: Frontend URLs for CORS
- \`CORS_ORIGIN\`: Allowed origins for CORS

## Authentication Flow

1. Generate RSA keys with \`npm run keys:setup\`
2. Use private key to sign JWTs in your authentication logic
3. Clients can verify JWTs using the public key from \`/.well-known/jwks.json\`
4. The JWKS endpoint is automatically served by the Express app

## License

MIT

# Run DB on docker
docker run \
 --rm \
 --name auraflix \
 -e POSTGRES_USER=lonewolf \
 -e POSTGRES_PASSWORD=lonewolf \
 -e POSTGRES_DB=${PROJECT_NAME} \
 -p 5432:5432 \
 -d postgres

EOF

# Create a simple package.json validation script
cat > scripts/validate-setup.mjs << 'EOF'
import fs from 'fs';
import path from 'path';

console.log('🔍 Validating project setup...');

const requiredFiles = [
  'package.json',
  'tsconfig.json',
  '.env',
  'prisma/schema.prisma',
  'src/server.ts',
  'src/app.ts',
  'src/utils/config.ts',
  'scripts/generateKeys.mjs',
  'scripts/publicPemToJwks.mjs'
];

const requiredDirs = [
  'src',
  'src/controllers',
  'src/middleware',
  'src/routes',
  'src/services',
  'src/utils',
  'src/types',
  'src/lib',
  'scripts',
  'prisma',
  'certs',
  'public/.well-known'
];

let allValid = true;

// Check files
console.log('\n📄 Checking required files...');
requiredFiles.forEach(file => {
  if (fs.existsSync(file)) {
    console.log(`✅ ${file}`);
  } else {
    console.log(`❌ ${file} - MISSING`);
    allValid = false;
  }
});

// Check directories
console.log('\n📁 Checking required directories...');
requiredDirs.forEach(dir => {
  if (fs.existsSync(dir)) {
    console.log(`✅ ${dir}/`);
  } else {
    console.log(`❌ ${dir}/ - MISSING`);
    allValid = false;
  }
});

// Check package.json scripts
console.log('\n🔧 Checking npm scripts...');
try {
  const pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));
  const requiredScripts = [
    'dev', 'build', 'start', 'lint', 'keys:setup', 'db:generate'
  ];
  
  requiredScripts.forEach(script => {
    if (pkg.scripts && pkg.scripts[script]) {
      console.log(`✅ npm run ${script}`);
    } else {
      console.log(`❌ npm run ${script} - MISSING`);
      allValid = false;
    }
  });
} catch (error) {
  console.log(`❌ Error reading package.json: ${error.message}`);
  allValid = false;
}

console.log('\n' + '='.repeat(50));
if (allValid) {
  console.log('🎉 Project setup validation passed!');
  console.log('\nNext steps:');
  console.log('1. Update your .env file with actual values');
  console.log('2. Run: npm run keys:setup');
  console.log('3. Run: npm run db:generate');
  console.log('4. Run: npm run dev');
} else {
  console.log('❌ Project setup validation failed!');
  console.log('Please check the missing files/directories above.');
  process.exit(1);
}
EOF

# Add validation script to package.json
npm pkg set "scripts.validate=node scripts/validate-setup.mjs"

print_success "✅ Backend project setup completed!"
print_success "Project structure created with enhanced features:"
echo ""
print_status "📁 Created directories:"
echo "   - src/ (with controllers, middleware, routes, services, utils, types, lib)"
echo "   - scripts/ (RSA key generation utilities)"
echo "   - certs/ (for RSA keys - excluded from git)"
echo "   - public/.well-known/ (for JWKS endpoint)"
echo ""
print_status "🔧 Added TypeScript path aliases:"
echo "   - @/* for clean imports"
echo "   - @/controllers/*, @/middleware/*, etc."
echo ""
print_status "🔐 Security features:"
echo "   - RSA key pair generation scripts"
echo "   - JWKS endpoint support"
echo "   - Enhanced security middleware"
echo ""
print_status "📝 Next steps:"
echo "   1. cd ${PROJECT_NAME}/backend"
echo "   2. Update .env with your database URL and secrets"
echo "   3. npm run keys:setup    # Generate RSA keys"
echo "   4. npm run db:generate   # Generate Prisma client"
echo "   5. npm run db:push       # Set up database schema"
echo "   6. npm run db:seed       # Seed with sample data (optional)"
echo "   7. npm run dev           # Start development server"
echo ""
print_status "🔍 You can also run 'npm run validate' to check the setup"
echo ""
print_warning "🔒 Security reminder: Never commit files in certs/ directory!"

# Navigate back to the backend directory for user convenience
code .
print_success "✨ Ready to code!"
