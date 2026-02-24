# Menggunakan image SDK .NET 10 sebagai builder
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /app

# Copy csproj dan restore dependencies
COPY *.csproj ./
RUN dotnet restore

# Copy sisa file dan build
COPY . ./
RUN dotnet publish -c Release -o out

# Menggunakan image runtime .NET 10 yang lebih kecil
FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app/out .

# Ekspos port 8080 (standar cloud)
EXPOSE 8080
ENV ASPNETCORE_URLS=http://+:8080

ENTRYPOINT ["dotnet", "Dms.Api.dll"]
