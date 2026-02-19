# Stage 1: Install dependencies
FROM node:20-alpine AS build
WORKDIR /usr/src/app
COPY package*.json ./
RUN npm install

# Stage 2: Copy files and run the application
FROM node:20-alpine
WORKDIR /usr/src/app
COPY --from=build /usr/src/app/node_modules ./node_modules
COPY . .
EXPOSE 3000
CMD ["npm", "start"]
# CMD ["node", "server.js"]


# FROM node:20-alpine AS build
# WORKDIR /usr/src/app
# COPY package*.json ./
# RUN npm ci --omit=dev && npm cache clean --force


# FROM node:20-alpine
# WORKDIR /usr/src/app
# RUN addgroup -S nodejs && adduser -S nodejs -G nodejs
# COPY --from=build /usr/src/app/node_modules ./node_modules
# COPY . .
# RUN chown -R nodejs:nodejs /usr/src/app
# USER nodejs
# EXPOSE 3000
# CMD ["npm", "run", "start"]
