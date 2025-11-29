-- Raw Games
CREATE OR REPLACE TABLE stg_games AS
SELECT unnest(games).app_details.data AS data
FROM read_json_auto('/Users/yuliia/Documents/assignment4/steam_2025_5k-dataset-games_20250831.json', maximum_object_size=500000000);

-- Raw Reviews
CREATE OR REPLACE TABLE stg_reviews AS
SELECT
    unnest(reviews).appid AS appid,
    unnest(reviews).review_data.query_summary AS summary
FROM read_json_auto('/Users/yuliia/Documents/assignment4/steam_2025_5k-dataset-reviews_20250901.json.gz', maximum_object_size=500000000);


CREATE OR REPLACE TABLE games AS
SELECT
    data.steam_appid AS appid,
    data.name AS game_name,
    data.type AS type,
    data.is_free AS is_free,
    RIGHT(data.release_date.date, 4) AS release_year,
    TRY_CAST(data.price_overview.final AS DOUBLE) / 100 AS price
FROM stg_games;

-- Unnest Genres
CREATE OR REPLACE TABLE games_genres AS
SELECT
    data.steam_appid AS appid,
    g.description AS genre
FROM stg_games, UNNEST(data.genres) AS t(g);

-- Unnest Developers
CREATE OR REPLACE TABLE games_developers AS
SELECT
    data.steam_appid AS appid,
    d AS developer
FROM stg_games, UNNEST(data.developers) AS t(d);

-- Unnest Categories
CREATE OR REPLACE TABLE games_categories AS
SELECT
    data.steam_appid AS appid,
    c.description AS category
FROM stg_games, UNNEST(data.categories) AS t(c);

-- Genres with the highest average price (excluding free games)
SELECT
    g.genre,
    COUNT(*) as game_count,
    ROUND(AVG(m.price), 2) as avg_price_usd
FROM games_genres g
JOIN games m ON g.appid = m.appid
WHERE m.price > 0
GROUP BY g.genre
HAVING count(*) > 10
ORDER BY avg_price_usd DESC
LIMIT 10;

-- The growth of the number of "Indie" games
SELECT
    m.release_year,
    COUNT(*) as total_games,
    COUNT(CASE WHEN g.genre = 'Indie' THEN 1 END) as indie_games
FROM games m
JOIN games_genres g ON m.appid = g.appid
WHERE m.release_year >= '2010'
  AND m.release_year <= '2025'
GROUP BY m.release_year
ORDER BY m.release_year DESC;

-- Controller games vs. mouse/keyboard games
SELECT
    CASE
        WHEN category LIKE '%Controller%' THEN 'Controller Support'
        ELSE 'Keyboard/Mouse Only'
    END as input_type,
    COUNT(*) as count
FROM games_categories
GROUP BY input_type;

-- The developers with the most games
SELECT
    developer,
    COUNT(*) as games_released
FROM games_developers
GROUP BY developer
ORDER BY games_released DESC
LIMIT 10;

-- Free vs. paid games
SELECT
    is_free,
    COUNT(*) as count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM games), 1) as percentage
FROM games
GROUP BY is_free;

-- For visualization
COPY (
    SELECT
        g.genre,
        m.game_name,
        m.price,
        m.release_year
    FROM games_genres g
    JOIN games m ON g.appid = m.appid
    WHERE m.price > 0
) TO '/Users/yuliia/Documents/assignment4/steam_clean_data.csv' (HEADER, DELIMITER ',');
