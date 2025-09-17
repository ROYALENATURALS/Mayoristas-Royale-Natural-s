# Mayoristas-Royale-Natural-s
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
  <title>Weather Dashboard</title>
  <style>
    body {
      font-family: 'Segoe UI', Arial, sans-serif;
      background: linear-gradient(135deg, #4f8ef7 0%, #9fd6ff 100%);
      color: #222;
      margin: 0;
      padding: 0;
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    .dashboard {
      background: rgba(255,255,255,0.95);
      border-radius: 16px;
      box-shadow: 0 8px 30px rgba(0,0,0,0.1);
      padding: 40px 30px;
      max-width: 350px;
      width: 100%;
      text-align: center;
    }
    .dashboard h1 {
      margin-bottom: 24px;
      font-size: 2rem;
      color: #316ab7;
    }
    .weather-info {
      margin: 20px 0;
    }
    .weather-info span {
      display: block;
      font-size: 1.2rem;
      margin: 6px 0;
    }
    input[type="text"] {
      padding: 10px;
      border-radius: 8px;
      border: 1px solid #bbb;
      width: 70%;
      margin-right: 4px;
      font-size: 1rem;
    }
    button {
      padding: 10px 18px;
      border-radius: 8px;
      border: none;
      background: #316ab7;
      color: #fff;
      font-size: 1rem;
      font-weight: bold;
      cursor: pointer;
      transition: background 0.2s;
    }
    button:hover {
      background: #205494;
    }
    .icon {
      font-size: 3rem;
    }
    .error {
      color: #ff3d3d;
      margin-top: 10px;
      font-weight: bold;
    }
  </style>
</head>
<body>
  <div class="dashboard">
    <h1>Weather Dashboard</h1>
    <form id="weatherForm">
      <input type="text" id="cityInput" placeholder="Ciudad, ej: Madrid" required />
      <button type="submit">Buscar</button>
    </form>
    <div class="weather-info" id="weatherInfo"></div>
    <div class="error" id="errorMsg"></div>
  </div>
  <script>
    // Proximamente agregaremos el código JavaScript aquí
  </script>
</body>
</html>
