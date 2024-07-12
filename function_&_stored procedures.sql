--
-- PostgreSQL database dump
--

-- Dumped from database version 16.3
-- Dumped by pg_dump version 16.3

-- Started on 2024-07-12 16:50:26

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
-- TOC entry 245 (class 1255 OID 17019)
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
-- TOC entry 253 (class 1255 OID 17080)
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
-- TOC entry 230 (class 1255 OID 16998)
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
-- TOC entry 252 (class 1255 OID 16964)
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
-- TOC entry 243 (class 1255 OID 16992)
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
-- TOC entry 246 (class 1255 OID 17056)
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
-- TOC entry 244 (class 1255 OID 17002)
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
-- TOC entry 251 (class 1255 OID 17079)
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
-- TOC entry 248 (class 1255 OID 17067)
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
-- TOC entry 247 (class 1255 OID 17063)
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
-- TOC entry 229 (class 1255 OID 16997)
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
-- TOC entry 249 (class 1255 OID 17070)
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
-- TOC entry 242 (class 1255 OID 16991)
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
-- TOC entry 250 (class 1255 OID 17072)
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
-- TOC entry 4921 (class 0 OID 0)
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
    running_total_spending numeric(10,3)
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
-- TOC entry 4922 (class 0 OID 0)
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
-- TOC entry 4923 (class 0 OID 0)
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
-- TOC entry 4924 (class 0 OID 0)
-- Dependencies: 220
-- Name: product_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.product_id_seq OWNED BY public.product.id;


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
-- TOC entry 4925 (class 0 OID 0)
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
-- TOC entry 4926 (class 0 OID 0)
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
-- TOC entry 4927 (class 0 OID 0)
-- Dependencies: 224
-- Name: sale_order_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sale_order_item_id_seq OWNED BY public.sale_order_item.id;


--
-- TOC entry 4741 (class 2604 OID 17041)
-- Name: favourite id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite ALTER COLUMN id SET DEFAULT nextval('public.favourite_id_seq'::regclass);


--
-- TOC entry 4732 (class 2604 OID 16743)
-- Name: member id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member ALTER COLUMN id SET DEFAULT nextval('public.member_id_seq'::regclass);


--
-- TOC entry 4734 (class 2604 OID 16744)
-- Name: member_role id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member_role ALTER COLUMN id SET DEFAULT nextval('public.member_role_id_seq'::regclass);


--
-- TOC entry 4735 (class 2604 OID 16745)
-- Name: product id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.product ALTER COLUMN id SET DEFAULT nextval('public.product_id_seq'::regclass);


--
-- TOC entry 4740 (class 2604 OID 16969)
-- Name: review review_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review ALTER COLUMN review_id SET DEFAULT nextval('public.review_review_id_seq'::regclass);


--
-- TOC entry 4738 (class 2604 OID 16746)
-- Name: sale_order id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order ALTER COLUMN id SET DEFAULT nextval('public.sale_order_id_seq'::regclass);


--
-- TOC entry 4739 (class 2604 OID 16747)
-- Name: sale_order_item id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order_item ALTER COLUMN id SET DEFAULT nextval('public.sale_order_item_id_seq'::regclass);


--
-- TOC entry 4760 (class 2606 OID 17043)
-- Name: favourite favourite_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite
    ADD CONSTRAINT favourite_pkey PRIMARY KEY (id);


--
-- TOC entry 4744 (class 2606 OID 16749)
-- Name: member member_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_email_key UNIQUE (email);


--
-- TOC entry 4746 (class 2606 OID 16751)
-- Name: member member_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_pkey PRIMARY KEY (id);


--
-- TOC entry 4750 (class 2606 OID 16753)
-- Name: member_role member_role_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member_role
    ADD CONSTRAINT member_role_pkey PRIMARY KEY (id);


--
-- TOC entry 4748 (class 2606 OID 16755)
-- Name: member member_username_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_username_key UNIQUE (username);


--
-- TOC entry 4752 (class 2606 OID 16757)
-- Name: product product_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_pkey PRIMARY KEY (id);


--
-- TOC entry 4758 (class 2606 OID 16974)
-- Name: review review_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_pkey PRIMARY KEY (review_id);


--
-- TOC entry 4756 (class 2606 OID 16759)
-- Name: sale_order_item sale_order_item_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT sale_order_item_pkey PRIMARY KEY (id);


--
-- TOC entry 4754 (class 2606 OID 16761)
-- Name: sale_order sale_order_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order
    ADD CONSTRAINT sale_order_pkey PRIMARY KEY (id);


--
-- TOC entry 4769 (class 2606 OID 17044)
-- Name: favourite favourite_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite
    ADD CONSTRAINT favourite_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(id);


--
-- TOC entry 4770 (class 2606 OID 17091)
-- Name: favourite favourite_member_id_fkey1; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite
    ADD CONSTRAINT favourite_member_id_fkey1 FOREIGN KEY (member_id) REFERENCES public.member(id) ON UPDATE SET NULL ON DELETE SET NULL;


--
-- TOC entry 4771 (class 2606 OID 17049)
-- Name: favourite favourite_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite
    ADD CONSTRAINT favourite_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(id);


--
-- TOC entry 4772 (class 2606 OID 17096)
-- Name: favourite favourite_product_id_fkey1; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.favourite
    ADD CONSTRAINT favourite_product_id_fkey1 FOREIGN KEY (product_id) REFERENCES public.product(id) ON UPDATE SET NULL ON DELETE SET NULL;


--
-- TOC entry 4761 (class 2606 OID 16762)
-- Name: member fk_member_role_id; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT fk_member_role_id FOREIGN KEY (role) REFERENCES public.member_role(id);


--
-- TOC entry 4763 (class 2606 OID 16767)
-- Name: sale_order_item fk_sale_order_item_product; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT fk_sale_order_item_product FOREIGN KEY (product_id) REFERENCES public.product(id);


--
-- TOC entry 4764 (class 2606 OID 16772)
-- Name: sale_order_item fk_sale_order_item_sale_order; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT fk_sale_order_item_sale_order FOREIGN KEY (sale_order_id) REFERENCES public.sale_order(id);


--
-- TOC entry 4762 (class 2606 OID 16777)
-- Name: sale_order fk_sale_order_member; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sale_order
    ADD CONSTRAINT fk_sale_order_member FOREIGN KEY (member_id) REFERENCES public.member(id);


--
-- TOC entry 4765 (class 2606 OID 16975)
-- Name: review review_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(id);


--
-- TOC entry 4766 (class 2606 OID 17081)
-- Name: review review_member_id_fkey1; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_member_id_fkey1 FOREIGN KEY (member_id) REFERENCES public.member(id) ON UPDATE SET NULL ON DELETE SET NULL;


--
-- TOC entry 4767 (class 2606 OID 16980)
-- Name: review review_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(id);


--
-- TOC entry 4768 (class 2606 OID 17086)
-- Name: review review_product_id_fkey1; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_product_id_fkey1 FOREIGN KEY (product_id) REFERENCES public.product(id) ON UPDATE SET NULL ON DELETE SET NULL;


-- Completed on 2024-07-12 16:50:26

--
-- PostgreSQL database dump complete
--

