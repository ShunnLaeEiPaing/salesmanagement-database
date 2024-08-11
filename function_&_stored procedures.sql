--
-- PostgreSQL database dump
--

-- Dumped from database version 16.3
-- Dumped by pg_dump version 16.3

-- Started on 2024-08-12 00:39:00

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 252 (class 1255 OID 17019)
-- Name: addtofavourite(integer, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.addtofavourite(IN p_member_id integer, IN p_product_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN 
	IF EXISTS(
	SELECT * FROM favourite 
	WHERE member_id = p_member_id AND product_id = p_product_id
	)THEN
	RAISE EXCEPTION 'This item is already in your favourite list';
END IF;

	IF NOT EXISTS(
		SELECT 1 FROM product
		WHERE id = p_product_id
	)THEN 
		RAISE EXCEPTION 'This item does not exist';
END IF;

INSERT INTO favourite (member_id, product_id, created_at)
VALUES (p_member_id, p_product_id, CURRENT_TIMESTAMP);

END;
$$;


ALTER PROCEDURE public.addtofavourite(IN p_member_id integer, IN p_product_id integer) OWNER TO postgres;

--
-- TOC entry 262 (class 1255 OID 22310)
-- Name: apply_referral_code(integer, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.apply_referral_code(IN p_new_user_id integer, IN p_referral_code character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_referrer_id INT;
    v_referrer_code VARCHAR;
BEGIN
    -- Check if the referral code exists and get the referrer ID and referral code
    SELECT id, referral_code INTO v_referrer_id, v_referrer_code
    FROM member
    WHERE referral_code = p_referral_code;

    -- If the referral code does not exist, raise an exception
    IF v_referrer_id IS NULL THEN
        RAISE EXCEPTION 'Referral code does not exist';
    END IF;

    -- Check if the new user is trying to use their own referral code
    IF p_new_user_id = v_referrer_id THEN
        RAISE EXCEPTION 'Cannot use your own referral code';
    END IF;

    -- Apply the referral and update credits
    -- Award credits to the new user
    UPDATE member
    SET credits = credits + 5
    WHERE id = p_new_user_id;

    -- Award credits to the referrer
    UPDATE member
    SET credits = credits + 10
    WHERE id = v_referrer_id;
END;
$$;


ALTER PROCEDURE public.apply_referral_code(IN p_new_user_id integer, IN p_referral_code character varying) OWNER TO postgres;

--
-- TOC entry 260 (class 1255 OID 17080)
-- Name: calculate_clv(); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.calculate_clv()
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_member_id INT;
    v_total_spent DECIMAL;
    v_total_orders INT;
    v_first_order_date DATE;
    v_most_recent_order_date DATE;
    v_customer_lifetime DECIMAL;
    v_average_purchase DECIMAL;
    v_purchase_frequency DECIMAL;
    v_clv DECIMAL;
BEGIN
    -- Loop through each member
    FOR v_member_id IN (SELECT id FROM member) LOOP
        -- Reset variables for each member
        v_total_spent := 0;
        v_total_orders := 0;
        v_first_order_date := NULL;
        v_most_recent_order_date := NULL;
        v_customer_lifetime := 0;
        v_average_purchase := NULL;
        v_purchase_frequency := NULL;
        v_clv := NULL;

        -- Calculate total spent, total orders, first order date, and most recent order date
        SELECT SUM(p.unit_price * oi.quantity), COUNT(*), MIN(so.order_datetime), MAX(so.order_datetime)
        INTO v_total_spent, v_total_orders, v_first_order_date, v_most_recent_order_date
        FROM sale_order so
        JOIN sale_order_item oi ON so.id = oi.sale_order_id
        JOIN product p ON p.id = oi.product_id
        WHERE so.member_id = v_member_id
          AND so.status = 'COMPLETED';

        -- Calculate customer lifetime
        IF v_first_order_date IS NOT NULL AND v_most_recent_order_date IS NOT NULL THEN
            v_customer_lifetime := (v_most_recent_order_date - v_first_order_date) / 365.0;
        END IF;

        -- Calculate average purchase value
        IF v_total_orders > 0 THEN
            v_average_purchase := v_total_spent / v_total_orders;
        END IF;

        -- Calculate purchase frequency
        IF v_customer_lifetime > 0 THEN
            v_purchase_frequency := v_total_orders / v_customer_lifetime;
        END IF;

        -- Calculate CLV
        IF v_average_purchase IS NOT NULL AND v_purchase_frequency IS NOT NULL THEN
            v_clv := v_average_purchase * v_purchase_frequency * 2; -- Assuming retention period of 2 years
        END IF;

        -- Update CLV column in the member table
        UPDATE member SET clv = v_clv WHERE id = v_member_id;
    END LOOP;
END;
$$;


ALTER PROCEDURE public.calculate_clv() OWNER TO postgres;

--
-- TOC entry 237 (class 1255 OID 16998)
-- Name: compute_running_total_spending(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.compute_running_total_spending() RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
	UPDATE member m
	SET running_total_spending = (
		SELECT SUM(p.unit_price * soi.quantity)
		FROM sale_order so 
		JOIN sale_order_item soi ON so.id = soi.sale_order_id
		JOIN product p ON p.id = soi.product_id
		WHERE so.member_id = m.id
		AND so.status = 'COMPLETED'
		)
	WHERE m.last_login_on >= NOW() - INTERVAL '6 months';

UPDATE member m
SET running_total_spending = NULL
WHERE m.last_login_on < NOW() - INTERVAL '6 months';

END;
$$;


ALTER FUNCTION public.compute_running_total_spending() OWNER TO postgres;

--
-- TOC entry 259 (class 1255 OID 16964)
-- Name: create_review(integer, integer, integer, text, date); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.create_review(IN p_member_id integer, IN p_product_id integer, IN p_rating integer, IN p_review_text text, IN p_review_date date)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check if the rating is within the valid range
    IF p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Invalid rating';
    END IF;
    
    -- Check if a review already exists for the member and order item
    IF EXISTS (
        SELECT 1 FROM review
        WHERE member_id = p_member_id
        AND product_id = p_product_id
    ) THEN
        RAISE EXCEPTION 'A review already exists for this member and item';
    END IF;

    -- Check if the member has a completed order for this item
    IF NOT EXISTS (
        SELECT 1 FROM sale_order s 
        JOIN sale_order_item so ON s.id = so.sale_order_id
        WHERE s.member_id = p_member_id
        AND so.product_id = p_product_id
        AND s.status = 'COMPLETED' 
    ) THEN
        RAISE EXCEPTION 'Member has no completed order for this item';
    END IF;

    -- Insert the new review
    INSERT INTO review (member_id, product_id, rating, review_text, review_date)
    VALUES (p_member_id, p_product_id, p_rating, p_review_text, p_review_date);
END;
$$;


ALTER PROCEDURE public.create_review(IN p_member_id integer, IN p_product_id integer, IN p_rating integer, IN p_review_text text, IN p_review_date date) OWNER TO postgres;

--
-- TOC entry 250 (class 1255 OID 16992)
-- Name: delete_review(integer, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.delete_review(IN p_review_id integer, IN p_member_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN 
	IF NOT EXISTS(
	SELECT 1 FROM review 
	WHERE member_id = p_member_id
	AND review_id = p_review_id
	)
	THEN RAISE EXCEPTION 'The member does not belong to the review';
END IF;
	DELETE FROM review WHERE review_id = p_review_id;
END;
$$;


ALTER PROCEDURE public.delete_review(IN p_review_id integer, IN p_member_id integer) OWNER TO postgres;

--
-- TOC entry 253 (class 1255 OID 17056)
-- Name: deletefav(integer, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.deletefav(IN p_fav_id integer, IN p_member_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN 
    IF NOT EXISTS (
        SELECT 1 FROM favourite 
        WHERE id = p_fav_id AND member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'The member does not belong to this favorite product';
    END IF;

    DELETE FROM favourite WHERE id = p_fav_id AND member_id = p_member_id;

END;
$$;


ALTER PROCEDURE public.deletefav(IN p_fav_id integer, IN p_member_id integer) OWNER TO postgres;

--
-- TOC entry 261 (class 1255 OID 22309)
-- Name: generate_referral_code(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.generate_referral_code(p_user_id integer) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE member
    SET referral_code = CONCAT('REF', LPAD(p_user_id::TEXT, 6, '0'))
    WHERE id = p_user_id;
END;
$$;


ALTER FUNCTION public.generate_referral_code(p_user_id integer) OWNER TO postgres;

--
-- TOC entry 251 (class 1255 OID 17002)
-- Name: get_age_group_spending(integer, character, numeric, numeric); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_age_group_spending(p_member_id integer, p_gender character, p_min_spending numeric, p_min_member_spending numeric) RETURNS TABLE(age_group text, total_spending numeric, membercount bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_role INT;
BEGIN
    SELECT role INTO v_role FROM member WHERE id = p_member_id;

    IF v_role <> 2 THEN
        RAISE EXCEPTION 'Only admins can access this feature';
    END IF;

    RETURN QUERY
        WITH member_spending AS (
            SELECT 
                CASE 
                    WHEN EXTRACT(YEAR FROM CURRENT_TIMESTAMP) - EXTRACT(YEAR FROM dob) BETWEEN 18 AND 29 THEN '18-29'
                    WHEN EXTRACT(YEAR FROM CURRENT_TIMESTAMP) - EXTRACT(YEAR FROM dob) BETWEEN 30 AND 39 THEN '30-39'
                    WHEN EXTRACT(YEAR FROM CURRENT_TIMESTAMP) - EXTRACT(YEAR FROM dob) BETWEEN 40 AND 49 THEN '40-49'
                    WHEN EXTRACT(YEAR FROM CURRENT_TIMESTAMP) - EXTRACT(YEAR FROM dob) BETWEEN 50 AND 59 THEN '50-59'
                END AS age_group,
                m.id AS member_id,
                SUM(p.unit_price * soi.quantity) AS total_spending
            FROM 
                sale_order so
            JOIN 
                sale_order_item soi ON soi.sale_order_id = so.id
            JOIN 
                product p ON p.id = soi.product_id
            JOIN 
                member m ON m.id = so.member_id
            WHERE 
                (p_gender IS NULL OR p_gender = m.gender)
            GROUP BY 
                CASE 
                    WHEN EXTRACT(YEAR FROM CURRENT_TIMESTAMP) - EXTRACT(YEAR FROM dob) BETWEEN 18 AND 29 THEN '18-29'
                    WHEN EXTRACT(YEAR FROM CURRENT_TIMESTAMP) - EXTRACT(YEAR FROM dob) BETWEEN 30 AND 39 THEN '30-39'
                    WHEN EXTRACT(YEAR FROM CURRENT_TIMESTAMP) - EXTRACT(YEAR FROM dob) BETWEEN 40 AND 49 THEN '40-49'
                    WHEN EXTRACT(YEAR FROM CURRENT_TIMESTAMP) - EXTRACT(YEAR FROM dob) BETWEEN 50 AND 59 THEN '50-59'
                END,
                m.id
		HAVING 
		(p_min_spending IS NULL OR SUM(p.unit_price * soi.quantity) >= p_min_spending)
        )
        SELECT 
            ms.age_group,
            SUM(ms.total_spending) AS total_spending,
            COUNT(ms.member_id) AS memberCount
        FROM 
            member_spending ms
        WHERE 
			(p_min_member_spending IS NULL OR ms.total_spending >= p_min_member_spending) 
        GROUP BY 
            ms.age_group;
		
END;
$$;


ALTER FUNCTION public.get_age_group_spending(p_member_id integer, p_gender character, p_min_spending numeric, p_min_member_spending numeric) OWNER TO postgres;

--
-- TOC entry 258 (class 1255 OID 17079)
-- Name: get_all_favourite(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_all_favourite(p_member_id integer) RETURNS TABLE(fav_id integer, memberid integer, product_name character varying, remark character varying, created_at date)
    LANGUAGE plpgsql
    AS $$
BEGIN 
    IF NOT EXISTS (
        SELECT 1 FROM favourite 
        WHERE member_id = p_member_id
    ) THEN 
        RAISE EXCEPTION 'This member has no favourite item';
    END IF;

    RETURN QUERY
    SELECT f.id, f.member_id, p.name,f.remark, f.created_at
    FROM favourite f
    JOIN product p ON p.id = f.product_id
    WHERE f.member_id = p_member_id;

END;
$$;


ALTER FUNCTION public.get_all_favourite(p_member_id integer) OWNER TO postgres;

--
-- TOC entry 255 (class 1255 OID 17067)
-- Name: get_all_reviews(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_all_reviews(p_member_id integer) RETURNS TABLE(review_id integer, product_name character varying, rating integer, review_text text, review_date date)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT r.review_id,p.name, r.rating, r.review_text, r.review_date
    FROM review r
    JOIN product p ON p.id = r.product_id
    WHERE r.member_id = p_member_id;
END;
$$;


ALTER FUNCTION public.get_all_reviews(p_member_id integer) OWNER TO postgres;

--
-- TOC entry 254 (class 1255 OID 17063)
-- Name: get_favourite(integer, integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_favourite(p_member_id integer, p_product_id integer) RETURNS TABLE(fav_id integer, memberid integer, product_name character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN 
    IF NOT EXISTS (
        SELECT 1 FROM favourite 
        WHERE member_id = p_member_id
    ) THEN 
        RAISE EXCEPTION 'This member has no favourite item';
    END IF;

	IF NOT EXISTS(
		SELECT 1 FROM favourite
		WHERE product_id = p_product_id
	)THEN 
		RAISE EXCEPTION 'This product is not in the favourite list';
END IF;

    RETURN QUERY
    SELECT f.id, f.member_id, p.name
    FROM favourite f
    JOIN product p ON p.id = f.product_id
    WHERE f.member_id = p_member_id AND f.product_id = p_product_id;

END;
$$;


ALTER FUNCTION public.get_favourite(p_member_id integer, p_product_id integer) OWNER TO postgres;

--
-- TOC entry 236 (class 1255 OID 16997)
-- Name: get_review(integer, integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_review(p_member_id integer, p_review_id integer) RETURNS TABLE(review_id integer, product_name character varying, rating integer, review_text text, review_date date)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT r.review_id, p.name, r.rating, r.review_text, r.review_date
    FROM review r
    JOIN product p ON p.id = r.product_id
    WHERE r.member_id = p_member_id
	AND r.review_id = p_review_id
	ORDER BY review_id;
END;
$$;


ALTER FUNCTION public.get_review(p_member_id integer, p_review_id integer) OWNER TO postgres;

--
-- TOC entry 256 (class 1255 OID 17070)
-- Name: most_favourite_count(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.most_favourite_count(p_member_id integer) RETURNS TABLE(prod_id integer, prod_name character varying, fav_count bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN 
	IF p_member_id NOT IN (SELECT id FROM member WHERE role = 2)
	THEN 
		RAISE EXCEPTION 'Only the admins can access this feature';
END IF;
	 RETURN QUERY
	SELECT p.id AS prod_id , p.name AS prod_name , COUNT(*) AS fav_count
	FROM favourite f
	JOIN product p ON p.id = f.product_id
	GROUP BY p.id, p.name
	ORDER BY fav_count DESC;
END;
$$;


ALTER FUNCTION public.most_favourite_count(p_member_id integer) OWNER TO postgres;

--
-- TOC entry 263 (class 1255 OID 22128)
-- Name: place_orders(integer, integer[]); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.place_orders(IN p_member_id integer, IN p_cart_item_ids integer[], OUT p_out_of_stock_items text[])
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_cart_item_id integer;
    v_product_id integer;
    v_item_quantity integer;
    v_stock_quantity integer;
    v_sale_order_id integer;
    v_order_datetime timestamp;
BEGIN
    -- Initialize the output array
    p_out_of_stock_items := '{}';

    v_order_datetime := CURRENT_TIMESTAMP;

    -- Create a new sale order with status 'PACKING'
    INSERT INTO sale_order (member_id, order_datetime, status) 
        VALUES (p_member_id, v_order_datetime, 'PACKING') 
        RETURNING id INTO v_sale_order_id;
    
    -- Process each cart item
    FOR v_cart_item_id IN SELECT unnest(p_cart_item_ids)
    LOOP
        -- Check if the cart item belongs to the member's cart
        IF NOT EXISTS (
            SELECT 1
            FROM cart
            WHERE id = v_cart_item_id AND member_id = p_member_id
        ) THEN
            RAISE EXCEPTION 'Cart item % does not belong to member %', v_cart_item_id, p_member_id;
        END IF;

        -- Get product id and quantity from cart item
        SELECT product_id, quantity INTO v_product_id, v_item_quantity
        FROM cart
        WHERE id = v_cart_item_id;

        -- Check if there is enough stock quantity
        SELECT stock_quantity INTO v_stock_quantity
        FROM product
        WHERE id = v_product_id;

        IF v_stock_quantity >= v_item_quantity THEN
            -- Deduct stock quantity
            UPDATE product
            SET stock_quantity = stock_quantity - v_item_quantity
            WHERE id = v_product_id;

            -- Create sale order item details
            INSERT INTO sale_order_item (sale_order_id, product_id, quantity)
            VALUES (v_sale_order_id, v_product_id, v_item_quantity);

            -- Remove item from cart
            DELETE FROM cart
            WHERE id = v_cart_item_id;
        ELSE
            -- Add item to out of stock list
            p_out_of_stock_items := array_append(p_out_of_stock_items, (
                SELECT name
                FROM product
                WHERE id = v_product_id
            ));
            
            -- Raise a notice to log the out-of-stock item
            RAISE NOTICE 'Item % with product_id % has insufficient stock. Requested: %, Available: %',
                v_cart_item_id, v_product_id, v_item_quantity, v_stock_quantity;
                
            -- Proceed with the next item without raising an exception
            CONTINUE;
        END IF;
    END LOOP;
END;
$$;


ALTER PROCEDURE public.place_orders(IN p_member_id integer, IN p_cart_item_ids integer[], OUT p_out_of_stock_items text[]) OWNER TO postgres;

--
-- TOC entry 249 (class 1255 OID 16991)
-- Name: update_review(integer, integer, integer, text, date); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.update_review(IN p_member_id integer, IN p_review_id integer, IN p_rating integer, IN p_text text, IN p_review_date date)
    LANGUAGE plpgsql
    AS $$
BEGIN 
    IF NOT EXISTS(
        SELECT 1 FROM review 
        WHERE review_id = p_review_id
        AND member_id = p_member_id
    ) THEN 
        RAISE EXCEPTION 'Review does not exist or does not belong to the user';
    END IF;
    
    IF NOT EXISTS(
        SELECT 1 FROM sale_order s 
        JOIN sale_order_item so ON s.id = so.sale_order_id
        WHERE s.member_id = p_member_id
        AND s.status = 'COMPLETED' -- Assuming this is a requirement
    ) THEN 
        RAISE EXCEPTION 'The member has not completed the order for this item';
    END IF;

    UPDATE review 
    SET rating = p_rating,
        review_text = p_text,
        review_date = p_review_date
    WHERE review_id = p_review_id;
END;
$$;


ALTER PROCEDURE public.update_review(IN p_member_id integer, IN p_review_id integer, IN p_rating integer, IN p_text text, IN p_review_date date) OWNER TO postgres;

--
-- TOC entry 257 (class 1255 OID 17072)
-- Name: updatefav(integer, integer, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.updatefav(IN p_fav_id integer, IN p_member_id integer, IN p_remark character varying)
    LANGUAGE plpgsql
    AS $$
	BEGIN 
	    IF NOT EXISTS (
	        SELECT 1 FROM favourite 
	        WHERE id = p_fav_id AND member_id = p_member_id
	    ) THEN
	        RAISE EXCEPTION 'The member does not belong to this favorite product';
	    END IF;
	
	    UPDATE favourite SET remark = p_remark, created_at = CURRENT_TIMESTAMP
	    WHERE id = p_fav_id AND member_id = p_member_id;
	
	END;
$$;


ALTER PROCEDURE public.updatefav(IN p_fav_id integer, IN p_member_id integer, IN p_remark character varying) OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 231 (class 1259 OID 17440)
-- Name: _prisma_migrations; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public._prisma_migrations (
    id character varying(36) NOT NULL,
    checksum character varying(64) NOT NULL,
    finished_at timestamp with time zone,
    migration_name character varying(255) NOT NULL,
    logs text,
    rolled_back_at timestamp with time zone,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    applied_steps_count integer DEFAULT 0 NOT NULL
);


ALTER TABLE public._prisma_migrations OWNER TO postgres;

--
-- TOC entry 233 (class 1259 OID 21213)
-- Name: cart; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cart (
    id integer NOT NULL,
    member_id integer NOT NULL,
    product_id integer NOT NULL,
    quantity integer DEFAULT 1 NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.cart OWNER TO postgres;

--
-- TOC entry 232 (class 1259 OID 21212)
-- Name: cart_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cart_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cart_id_seq OWNER TO postgres;

--
-- TOC entry 4973 (class 0 OID 0)
-- Dependencies: 232
-- Name: cart_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cart_id_seq OWNED BY public.cart.id;


--
-- TOC entry 228 (class 1259 OID 17038)
-- Name: favourite; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.favourite (
    id integer NOT NULL,
    member_id integer,
    product_id integer,
    created_at date,
    remark character varying(255)
);


ALTER TABLE public.favourite OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 17037)
-- Name: favourite_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.favourite_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.favourite_id_seq OWNER TO postgres;

--
-- TOC entry 4974 (class 0 OID 0)
-- Dependencies: 227
-- Name: favourite_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.favourite_id_seq OWNED BY public.favourite.id;


--
-- TOC entry 215 (class 1259 OID 16716)
-- Name: member; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.member (
    id integer NOT NULL,
    username character varying(50) NOT NULL,
    email character varying(50) NOT NULL,
    dob date NOT NULL,
    password character varying(255) NOT NULL,
    role integer NOT NULL,
    gender character(1) NOT NULL,
    last_login_on timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    clv numeric(10,3),
    running_total_spending numeric(10,3),
    referral_code character varying(10),
    credits numeric(10,2) DEFAULT 0
);


ALTER TABLE public.member OWNER TO postgres;

--
-- TOC entry 216 (class 1259 OID 16720)
-- Name: member_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.member_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.member_id_seq OWNER TO postgres;

--
-- TOC entry 4975 (class 0 OID 0)
-- Dependencies: 216
-- Name: member_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.member_id_seq OWNED BY public.member.id;


--
-- TOC entry 217 (class 1259 OID 16721)
-- Name: member_role; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.member_role (
    id integer NOT NULL,
    name character varying(25)
);


ALTER TABLE public.member_role OWNER TO postgres;

--
-- TOC entry 218 (class 1259 OID 16724)
-- Name: member_role_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.member_role_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.member_role_id_seq OWNER TO postgres;

--
-- TOC entry 4976 (class 0 OID 0)
-- Dependencies: 218
-- Name: member_role_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.member_role_id_seq OWNED BY public.member_role.id;


--
-- TOC entry 219 (class 1259 OID 16725)
-- Name: product; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.product (
    id integer NOT NULL,
    name character varying(255),
    description text,
    unit_price numeric NOT NULL,
    stock_quantity numeric DEFAULT 0 NOT NULL,
    country character varying(100),
    product_type character varying(50),
    image_url character varying(255) DEFAULT '/images/product.png'::character varying,
    manufactured_on timestamp without time zone
);


ALTER TABLE public.product OWNER TO postgres;

--
-- TOC entry 220 (class 1259 OID 16732)
-- Name: product_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.product_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.product_id_seq OWNER TO postgres;

--
-- TOC entry 4977 (class 0 OID 0)
-- Dependencies: 220
-- Name: product_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.product_id_seq OWNED BY public.product.id;


--
-- TOC entry 235 (class 1259 OID 22295)
-- Name: referrals; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.referrals (
    referral_id integer NOT NULL,
    referrer_id integer NOT NULL,
    referral_code character varying(10) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.referrals OWNER TO postgres;

--
-- TOC entry 234 (class 1259 OID 22294)
-- Name: referrals_referral_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.referrals_referral_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.referrals_referral_id_seq OWNER TO postgres;

--
-- TOC entry 4978 (class 0 OID 0)
-- Dependencies: 234
-- Name: referrals_referral_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.referrals_referral_id_seq OWNED BY public.referrals.referral_id;


--
-- TOC entry 226 (class 1259 OID 16966)
-- Name: review; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.review (
    review_id integer NOT NULL,
    member_id integer NOT NULL,
    product_id integer NOT NULL,
    rating integer,
    review_text text NOT NULL,
    review_date date NOT NULL,
    CONSTRAINT review_rating_check CHECK (((rating >= 1) AND (rating <= 5)))
);


ALTER TABLE public.review OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 16965)
-- Name: review_review_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.review_review_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.review_review_id_seq OWNER TO postgres;

--
-- TOC entry 4979 (class 0 OID 0)
-- Dependencies: 225
-- Name: review_review_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.review_review_id_seq OWNED BY public.review.review_id;


--
-- TOC entry 221 (class 1259 OID 16733)
-- Name: sale_order; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sale_order (
    id integer NOT NULL,
    member_id integer,
    order_datetime timestamp without time zone NOT NULL,
    status character varying(10)
);


ALTER TABLE public.sale_order OWNER TO postgres;

--
-- TOC entry 222 (class 1259 OID 16736)
-- Name: sale_order_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sale_order_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sale_order_id_seq OWNER TO postgres;

--
-- TOC entry 4980 (class 0 OID 0)
-- Dependencies: 222
-- Name: sale_order_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sale_order_id_seq OWNED BY public.sale_order.id;


--
-- TOC entry 223 (class 1259 OID 16737)
-- Name: sale_order_item; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sale_order_item (
    id integer NOT NULL,
    sale_order_id integer NOT NULL,
    product_id integer NOT NULL,
    quantity numeric NOT NULL
);


ALTER TABLE public.sale_order_item OWNER TO postgres;

--
-- TOC entry 224 (class 1259 OID 16742)
-- Name: sale_order_item_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sale_order_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sale_order_item_id_seq OWNER TO postgres;

--
-- TOC entry 4981 (class 0 OID 0)
-- Dependencies: 224
-- Name: sale_order_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sale_order_item_id_seq OWNED BY public.sale_order_item.id;


--
-- TOC entry 230 (class 1259 OID 17419)
-- Name: supplier; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.supplier (
    id integer NOT NULL,
    company_name character varying(255) NOT NULL,
    descriptor text,
    address character varying(255),
    country character varying(100) NOT NULL,
    contact_email character varying(50) NOT NULL,
    company_url character varying(255),
    founded_date date,
    staff_size integer,
    specialization character varying(100),
    is_active boolean
);


ALTER TABLE public.supplier OWNER TO postgres;

--
-- TOC entry 229 (class 1259 OID 17418)
-- Name: supplier_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.supplier_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.supplier_id_seq OWNER TO postgres;

--
-- TOC entry 4982 (class 0 OID 0)
-- Dependencies: 229
-- Name: supplier_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.supplier_id_seq OWNED BY public.supplier.id;


--
-- TOC entry 4768 (class 2604 OID 21216)
-- Name: cart id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cart ALTER COLUMN id SET DEFAULT nextval('public.cart_id_seq'::regclass);


--
-- TOC entry 4764 (class 2604 OID 17041)
-- Name: favourite id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite ALTER COLUMN id SET DEFAULT nextval('public.favourite_id_seq'::regclass);


--
-- TOC entry 4754 (class 2604 OID 16743)
-- Name: member id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member ALTER COLUMN id SET DEFAULT nextval('public.member_id_seq'::regclass);


--
-- TOC entry 4757 (class 2604 OID 16744)
-- Name: member_role id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member_role ALTER COLUMN id SET DEFAULT nextval('public.member_role_id_seq'::regclass);


--
-- TOC entry 4758 (class 2604 OID 16745)
-- Name: product id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.product ALTER COLUMN id SET DEFAULT nextval('public.product_id_seq'::regclass);


--
-- TOC entry 4771 (class 2604 OID 22298)
-- Name: referrals referral_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.referrals ALTER COLUMN referral_id SET DEFAULT nextval('public.referrals_referral_id_seq'::regclass);


--
-- TOC entry 4763 (class 2604 OID 16969)
-- Name: review review_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review ALTER COLUMN review_id SET DEFAULT nextval('public.review_review_id_seq'::regclass);


--
-- TOC entry 4761 (class 2604 OID 16746)
-- Name: sale_order id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order ALTER COLUMN id SET DEFAULT nextval('public.sale_order_id_seq'::regclass);


--
-- TOC entry 4762 (class 2604 OID 16747)
-- Name: sale_order_item id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order_item ALTER COLUMN id SET DEFAULT nextval('public.sale_order_item_id_seq'::regclass);


--
-- TOC entry 4765 (class 2604 OID 17422)
-- Name: supplier id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.supplier ALTER COLUMN id SET DEFAULT nextval('public.supplier_id_seq'::regclass);


--
-- TOC entry 4803 (class 2606 OID 17448)
-- Name: _prisma_migrations _prisma_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public._prisma_migrations
    ADD CONSTRAINT _prisma_migrations_pkey PRIMARY KEY (id);


--
-- TOC entry 4805 (class 2606 OID 21220)
-- Name: cart cart_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cart
    ADD CONSTRAINT cart_pkey PRIMARY KEY (id);


--
-- TOC entry 4793 (class 2606 OID 17043)
-- Name: favourite favourite_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite
    ADD CONSTRAINT favourite_pkey PRIMARY KEY (id);


--
-- TOC entry 4775 (class 2606 OID 16749)
-- Name: member member_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_email_key UNIQUE (email);


--
-- TOC entry 4777 (class 2606 OID 16751)
-- Name: member member_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_pkey PRIMARY KEY (id);


--
-- TOC entry 4779 (class 2606 OID 22283)
-- Name: member member_referral_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_referral_code_key UNIQUE (referral_code);


--
-- TOC entry 4783 (class 2606 OID 16753)
-- Name: member_role member_role_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member_role
    ADD CONSTRAINT member_role_pkey PRIMARY KEY (id);


--
-- TOC entry 4781 (class 2606 OID 16755)
-- Name: member member_username_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_username_key UNIQUE (username);


--
-- TOC entry 4785 (class 2606 OID 16757)
-- Name: product product_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_pkey PRIMARY KEY (id);


--
-- TOC entry 4807 (class 2606 OID 22301)
-- Name: referrals referrals_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.referrals
    ADD CONSTRAINT referrals_pkey PRIMARY KEY (referral_id);


--
-- TOC entry 4809 (class 2606 OID 22303)
-- Name: referrals referrals_referral_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.referrals
    ADD CONSTRAINT referrals_referral_code_key UNIQUE (referral_code);


--
-- TOC entry 4791 (class 2606 OID 16974)
-- Name: review review_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_pkey PRIMARY KEY (review_id);


--
-- TOC entry 4789 (class 2606 OID 16759)
-- Name: sale_order_item sale_order_item_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT sale_order_item_pkey PRIMARY KEY (id);


--
-- TOC entry 4787 (class 2606 OID 16761)
-- Name: sale_order sale_order_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order
    ADD CONSTRAINT sale_order_pkey PRIMARY KEY (id);


--
-- TOC entry 4801 (class 2606 OID 17426)
-- Name: supplier supplier_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.supplier
    ADD CONSTRAINT supplier_pkey PRIMARY KEY (id);


--
-- TOC entry 4794 (class 1259 OID 22118)
-- Name: idx_company_founded; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_company_founded ON public.supplier USING btree (EXTRACT(month FROM founded_date));


--
-- TOC entry 4795 (class 1259 OID 22119)
-- Name: idx_count_specialization; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_count_specialization ON public.supplier USING btree (id, staff_size, specialization);


--
-- TOC entry 4796 (class 1259 OID 22120)
-- Name: idx_count_specialization_size; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_count_specialization_size ON public.supplier USING btree (specialization, staff_size, id);


--
-- TOC entry 4797 (class 1259 OID 22116)
-- Name: idx_country_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_country_active ON public.supplier USING btree (country, is_active);


--
-- TOC entry 4798 (class 1259 OID 22115)
-- Name: idx_email; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_email ON public.supplier USING btree (contact_email);


--
-- TOC entry 4799 (class 1259 OID 22117)
-- Name: idx_founded_date; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_founded_date ON public.supplier USING btree (founded_date);


--
-- TOC entry 4822 (class 2606 OID 21221)
-- Name: cart cart_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cart
    ADD CONSTRAINT cart_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(id);


--
-- TOC entry 4823 (class 2606 OID 21226)
-- Name: cart cart_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cart
    ADD CONSTRAINT cart_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(id);


--
-- TOC entry 4818 (class 2606 OID 17044)
-- Name: favourite favourite_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite
    ADD CONSTRAINT favourite_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(id);


--
-- TOC entry 4819 (class 2606 OID 17091)
-- Name: favourite favourite_member_id_fkey1; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite
    ADD CONSTRAINT favourite_member_id_fkey1 FOREIGN KEY (member_id) REFERENCES public.member(id) ON UPDATE SET NULL ON DELETE SET NULL;


--
-- TOC entry 4820 (class 2606 OID 17049)
-- Name: favourite favourite_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite
    ADD CONSTRAINT favourite_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(id);


--
-- TOC entry 4821 (class 2606 OID 17096)
-- Name: favourite favourite_product_id_fkey1; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite
    ADD CONSTRAINT favourite_product_id_fkey1 FOREIGN KEY (product_id) REFERENCES public.product(id) ON UPDATE SET NULL ON DELETE SET NULL;


--
-- TOC entry 4810 (class 2606 OID 16762)
-- Name: member fk_member_role_id; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT fk_member_role_id FOREIGN KEY (role) REFERENCES public.member_role(id);


--
-- TOC entry 4812 (class 2606 OID 16767)
-- Name: sale_order_item fk_sale_order_item_product; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT fk_sale_order_item_product FOREIGN KEY (product_id) REFERENCES public.product(id);


--
-- TOC entry 4813 (class 2606 OID 16772)
-- Name: sale_order_item fk_sale_order_item_sale_order; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT fk_sale_order_item_sale_order FOREIGN KEY (sale_order_id) REFERENCES public.sale_order(id);


--
-- TOC entry 4811 (class 2606 OID 16777)
-- Name: sale_order fk_sale_order_member; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order
    ADD CONSTRAINT fk_sale_order_member FOREIGN KEY (member_id) REFERENCES public.member(id);


--
-- TOC entry 4824 (class 2606 OID 22304)
-- Name: referrals referrals_referrer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.referrals
    ADD CONSTRAINT referrals_referrer_id_fkey FOREIGN KEY (referrer_id) REFERENCES public.member(id);


--
-- TOC entry 4814 (class 2606 OID 16975)
-- Name: review review_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(id);


--
-- TOC entry 4815 (class 2606 OID 17081)
-- Name: review review_member_id_fkey1; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_member_id_fkey1 FOREIGN KEY (member_id) REFERENCES public.member(id) ON UPDATE SET NULL ON DELETE SET NULL;


--
-- TOC entry 4816 (class 2606 OID 16980)
-- Name: review review_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(id);


--
-- TOC entry 4817 (class 2606 OID 17086)
-- Name: review review_product_id_fkey1; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_product_id_fkey1 FOREIGN KEY (product_id) REFERENCES public.product(id) ON UPDATE SET NULL ON DELETE SET NULL;


-- Completed on 2024-08-12 00:39:01

--
-- PostgreSQL database dump complete
--

