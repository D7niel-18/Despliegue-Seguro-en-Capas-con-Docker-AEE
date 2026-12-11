#### Prueba 1: estado y salud
```text

$ docker compose up -d --build
 Image despliegue-seguro-en-capas-con-docker-aee-app Building 
#1 [internal] load local bake definitions
#1 reading from stdin 677B 0.0s done
#1 DONE 0.0s

#2 [internal] load build definition from Dockerfile
#2 transferring dockerfile: 354B done
#2 DONE 0.0s

#3 [internal] load metadata for docker.io/library/node:20-alpine
#3 DONE 0.5s

#4 [internal] load .dockerignore
#4 transferring context: 69B done
#4 DONE 0.0s

#5 [internal] load build context
#5 transferring context: 125B done
#5 DONE 0.0s

#6 [1/5] FROM docker.io/library/node:20-alpine@sha256:fb4cd12c85ee03686f6af5362a0b0d56d50c58a04632e6c0fb8363f609372293
#6 resolve docker.io/library/node:20-alpine@sha256:fb4cd12c85ee03686f6af5362a0b0d56d50c58a04632e6c0fb8363f609372293 0.1s done
#6 DONE 0.1s

#7 [4/5] RUN npm install --omit=dev
#7 CACHED

#8 [2/5] WORKDIR /usr/src/app
#8 CACHED

#9 [3/5] COPY package*.json ./
#9 CACHED

#10 [5/5] COPY . .
#10 CACHED

#11 exporting to image
#11 exporting layers done
#11 exporting manifest sha256:d260ad76c15005080b05ed475f2fdfc55a88a8a6397da16832679655e327d0a7 done
#11 exporting config sha256:886c5d50fd20d7778693c147879a78cf48c077edf4455f8d295021f2a85bc019 done
#11 exporting attestation manifest sha256:8ef99104565d5f62a4033bca84754b1cb3305901f0d8963cf737f119171a63ca 0.0s done
#11 exporting manifest list sha256:7d920970c10e32f4ab505d138671a40427082437391b5c6c3eb92cde19754de6
#11 exporting manifest list sha256:7d920970c10e32f4ab505d138671a40427082437391b5c6c3eb92cde19754de6 0.0s done
#11 naming to docker.io/library/despliegue-seguro-en-capas-con-docker-aee-app:latest done
#11 unpacking to docker.io/library/despliegue-seguro-en-capas-con-docker-aee-app:latest 0.0s done
#11 DONE 0.2s

#12 resolving provenance for metadata file
#12 DONE 0.0s
 Image despliegue-seguro-en-capas-con-docker-aee-app Built 
 Container daw0614_proxy Running 
 Container daw0614_app Recreate 
