-- Sincroniza el catálogo con servicio_gpu/app/filtros.py. Se puede volver a correr.
insert into filtros (clave, nombre, descripcion) values
  ('media',      'Suave',         'Promedio k x k por canal; suaviza.'),
  ('nitidez',    'Nítido',        'Refuerza el píxel central frente a sus 4 vecinos.'),
  ('laplaciano', 'Contornos',     'Laplaciano 3x3 de la luminancia, en valor absoluto.'),
  ('ups',        'Graduación UPS','Confeti, bokeh y birretes en azul y dorado UPS (Pantone 281 y 130) cayendo sobre la foto, con tono cálido.'),
  ('acuarela',   'Acuarela',      'Manchas suaves con pigmento acumulado en los bordes y textura de papel.'),
  ('pelicula',   'Película',      'Película analógica: curva cálida, halación en las luces, viñeta y grano.'),
  ('glitch',     'Glitch VHS',    'Cinta VHS dañada: canales RGB corridos, franjas desplazadas, bloques corruptos, estática, color corrido y scanlines.'),
  ('neon',       'Neón',          'Bordes de Sobel coloreados por su dirección con brillo difuso sobre negro.')
on conflict (clave) do update
set nombre = excluded.nombre,
    descripcion = excluded.descripcion;

delete from filtros f
where f.clave in ('sobel', 'relieve')
  and not exists (
    select 1
    from procesamientos p
    where p.filtro = f.clave
  );
