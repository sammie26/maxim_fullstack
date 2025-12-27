--
-- PostgreSQL database dump
--

\restrict 8AOcrUZdd1TXdN2KELrH5HNwV4GzeGNNrST3C4unOG4Awf4yRhOU2lrvKCTzAce

-- Dumped from database version 18.1
-- Dumped by pg_dump version 18.1

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: uuid-ossp; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA public;


--
-- Name: EXTENSION "uuid-ossp"; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION "uuid-ossp" IS 'generate universally unique identifiers (UUIDs)';


--
-- Name: card_color; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.card_color AS ENUM (
    'orange',
    'pink',
    'black'
);


ALTER TYPE public.card_color OWNER TO postgres;

--
-- Name: card_status; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.card_status AS ENUM (
    'active',
    'frozen',
    'terminated'
);


ALTER TYPE public.card_status OWNER TO postgres;

--
-- Name: reward_tier; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.reward_tier AS ENUM (
    'Bronze',
    'Silver',
    'Gold',
    'Platinum',
    'Ascendant'
);


ALTER TYPE public.reward_tier OWNER TO postgres;

--
-- Name: transaction_category; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.transaction_category AS ENUM (
    'bill_pay',
    'p2p_sent',
    'p2p_received',
    'cashback',
    'bnpl_repayment'
);


ALTER TYPE public.transaction_category OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: cards; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cards (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    user_id uuid,
    card_name character varying(50),
    card_number character varying(16) NOT NULL,
    cvv character varying(3) NOT NULL,
    expiry_date date NOT NULL,
    pin_hash text NOT NULL,
    color public.card_color DEFAULT 'orange'::public.card_color,
    status public.card_status DEFAULT 'active'::public.card_status,
    balance numeric(15,2) DEFAULT 0.00,
    last_four character varying(4) NOT NULL
);


ALTER TABLE public.cards OWNER TO postgres;

--
-- Name: contacts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.contacts (
    user_id uuid NOT NULL,
    contact_id uuid NOT NULL,
    is_friend boolean DEFAULT false,
    is_favorite boolean DEFAULT false,
    last_contacted_at timestamp without time zone
);


ALTER TABLE public.contacts OWNER TO postgres;

--
-- Name: group_payment_members; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.group_payment_members (
    group_id uuid NOT NULL,
    member_id uuid NOT NULL,
    requested_amount numeric(15,2),
    is_paid boolean DEFAULT false
);


ALTER TABLE public.group_payment_members OWNER TO postgres;

--
-- Name: group_payments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.group_payments (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    host_id uuid,
    total_amount numeric(15,2),
    is_even_split boolean DEFAULT true,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.group_payments OWNER TO postgres;

--
-- Name: otp_codes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.otp_codes (
    email character varying(255) NOT NULL,
    otp_code character varying(10) NOT NULL,
    expires_at timestamp without time zone NOT NULL
);


ALTER TABLE public.otp_codes OWNER TO postgres;

--
-- Name: quiz_questions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.quiz_questions (
    id integer NOT NULL,
    quiz_id integer,
    question_text text NOT NULL,
    option_a text NOT NULL,
    option_b text NOT NULL,
    option_c text NOT NULL,
    option_d text NOT NULL,
    correct_option character(1) NOT NULL
);


ALTER TABLE public.quiz_questions OWNER TO postgres;

--
-- Name: quiz_questions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.quiz_questions_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.quiz_questions_id_seq OWNER TO postgres;

--
-- Name: quiz_questions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.quiz_questions_id_seq OWNED BY public.quiz_questions.id;


--
-- Name: quizzes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.quizzes (
    id integer NOT NULL,
    video_url_r2 text NOT NULL,
    title character varying(255) NOT NULL,
    total_xp_available integer DEFAULT 100
);


ALTER TABLE public.quizzes OWNER TO postgres;

--
-- Name: quizzes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.quizzes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.quizzes_id_seq OWNER TO postgres;

--
-- Name: quizzes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.quizzes_id_seq OWNED BY public.quizzes.id;


--
-- Name: transactions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.transactions (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    user_id uuid,
    card_id uuid,
    type public.transaction_category NOT NULL,
    amount numeric(15,2) NOT NULL,
    provider_name character varying(100),
    customer_id_10_digit character varying(10),
    recipient_id uuid,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.transactions OWNER TO postgres;

--
-- Name: user_rewards; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_rewards (
    user_id uuid NOT NULL,
    current_xp integer DEFAULT 0,
    tier public.reward_tier DEFAULT 'Bronze'::public.reward_tier,
    bnpl_limit integer DEFAULT 0
);


ALTER TABLE public.user_rewards OWNER TO postgres;

--
-- Name: users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    keycloak_id character varying(255) NOT NULL,
    email character varying(255) NOT NULL,
    phone_number character varying(20),
    dob date NOT NULL,
    national_id_hash character varying(255),
    is_verified boolean DEFAULT false,
    is_kyc_verified boolean DEFAULT false,
    referral_code character varying(10),
    referred_by_id uuid,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.users OWNER TO postgres;

--
-- Name: quiz_questions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.quiz_questions ALTER COLUMN id SET DEFAULT nextval('public.quiz_questions_id_seq'::regclass);


--
-- Name: quizzes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.quizzes ALTER COLUMN id SET DEFAULT nextval('public.quizzes_id_seq'::regclass);


--
-- Data for Name: cards; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cards (id, user_id, card_name, card_number, cvv, expiry_date, pin_hash, color, status, balance, last_four) FROM stdin;
954f4395-7a6f-4317-a04e-48c91f7691fd	6530ba87-1ce9-452f-a161-effca88805ea	Primary Debit	1234567812345678	123	2028-12-01	hashed_pin_string_here	pink	active	0.00	5678
2f1e56fb-de0f-455f-a2c7-3ca91e5cdc5f	6530ba87-1ce9-452f-a161-effca88805ea	Premium Black Credit	4111222233339981	999	2026-11-01	pbkdf2_sha256$600000$mock_hash_2	black	terminated	8830.50	9981
121a32dc-a76b-492a-a894-9e84b4e13e1f	2cd50e76-505c-46ca-9266-86930da7b514	Personal Pink Card	4444333322221111	789	2029-12-01	pbkdf2_sha256$600000$mock_hash_4	pink	active	1000.75	1111
917e6a59-f0ec-4f45-8746-e6bda86f205b	2cd50e76-505c-46ca-9266-86930da7b514	Orange Savings Card	5555666677778888	456	2028-05-01	pbkdf2_sha256$600000$mock_hash_3	orange	active	3600.00	8888
d42311a6-1bd3-4a8e-ad30-af957e2d7828	6530ba87-1ce9-452f-a161-effca88805ea	Main Pink Debit	5123456789012341	123	2027-08-01	1234	pink	active	3350.00	2341
\.


--
-- Data for Name: contacts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.contacts (user_id, contact_id, is_friend, is_favorite, last_contacted_at) FROM stdin;
2cd50e76-505c-46ca-9266-86930da7b514	6530ba87-1ce9-452f-a161-effca88805ea	f	t	2025-12-27 13:04:26.883854
\.


--
-- Data for Name: group_payment_members; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.group_payment_members (group_id, member_id, requested_amount, is_paid) FROM stdin;
\.


--
-- Data for Name: group_payments; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.group_payments (id, host_id, total_amount, is_even_split, created_at) FROM stdin;
\.


--
-- Data for Name: otp_codes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.otp_codes (email, otp_code, expires_at) FROM stdin;
\.


--
-- Data for Name: quiz_questions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.quiz_questions (id, quiz_id, question_text, option_a, option_b, option_c, option_d, correct_option) FROM stdin;
\.


--
-- Data for Name: quizzes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.quizzes (id, video_url_r2, title, total_xp_available) FROM stdin;
\.


--
-- Data for Name: transactions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.transactions (id, user_id, card_id, type, amount, provider_name, customer_id_10_digit, recipient_id, created_at) FROM stdin;
ab745dd5-22e2-49e6-9b7a-41cb1969c6e3	6530ba87-1ce9-452f-a161-effca88805ea	\N	p2p_received	2500.00	Transfer from Sarah	\N	\N	2025-12-26 23:35:50.259039
d0d69f04-780a-4727-baf1-69550652ec22	6530ba87-1ce9-452f-a161-effca88805ea	\N	bill_pay	120.50	Telecom Egypt - Internet	\N	\N	2025-12-26 21:35:50.259039
436025de-c566-4b02-bb6b-b3958b6c476d	6530ba87-1ce9-452f-a161-effca88805ea	\N	cashback	15.00	Friday Grocery Promo	\N	\N	2025-12-26 00:35:50.259039
1f058cb5-dfc5-48b7-a348-90cd6c4117b1	6530ba87-1ce9-452f-a161-effca88805ea	\N	p2p_sent	500.00	Dinner Split - Ahmed	\N	\N	2025-12-26 00:35:50.259039
2b7b7bd2-ce75-4f7e-b599-774d0dc88ea7	6530ba87-1ce9-452f-a161-effca88805ea	\N	bnpl_repayment	400.00	Sympl Installment	\N	\N	2025-12-25 00:35:50.259039
36d54a77-3b3c-45c6-a6b7-ddbe7a8751f4	2cd50e76-505c-46ca-9266-86930da7b514	\N	p2p_received	1000.00	\N	\N	\N	2025-12-27 08:03:48.584552
0b443ff2-0790-4d8c-8bfc-447cdca051c5	2cd50e76-505c-46ca-9266-86930da7b514	\N	p2p_received	15000.00	\N	\N	\N	2025-12-27 08:03:54.100998
a745dab4-5190-42a4-85d4-6e66f3e9da6b	2cd50e76-505c-46ca-9266-86930da7b514	\N	p2p_sent	15000.00	\N	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 08:08:07.719827
295f0640-20dc-4d46-9c17-586cfd0fdb8f	6530ba87-1ce9-452f-a161-effca88805ea	\N	p2p_received	15000.00	\N	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 08:08:07.719827
a5955127-d3cc-4674-ae97-ccdeef1a40a7	2cd50e76-505c-46ca-9266-86930da7b514	\N	p2p_received	15000.00	\N	\N	\N	2025-12-27 08:08:27.835483
1c2f0df9-f2bd-4ada-8c8b-f6d7c283a67f	2cd50e76-505c-46ca-9266-86930da7b514	\N	p2p_sent	15000.00	Payment to you.	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 08:10:42.154782
8e584203-87fa-4c54-82e6-19275df9f0bf	6530ba87-1ce9-452f-a161-effca88805ea	\N	p2p_received	15000.00	Payment to you.	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 08:10:42.154782
f51d0af6-350b-49b1-8b75-765aa3d2d2ec	6530ba87-1ce9-452f-a161-effca88805ea	d42311a6-1bd3-4a8e-ad30-af957e2d7828	p2p_sent	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 10:02:39.399923
fe65641e-d83a-4f02-80fa-ad55493e81c3	6530ba87-1ce9-452f-a161-effca88805ea	\N	p2p_received	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 10:02:39.399923
a6a32a7e-86f3-4429-9f62-c44605020fb4	6530ba87-1ce9-452f-a161-effca88805ea	d42311a6-1bd3-4a8e-ad30-af957e2d7828	p2p_sent	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 10:06:33.717403
0081437d-bc50-44f3-85d7-17318fa767df	6530ba87-1ce9-452f-a161-effca88805ea	\N	p2p_received	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 10:06:33.717403
ebcc032d-f6a9-4428-8450-73bfb820baa6	6530ba87-1ce9-452f-a161-effca88805ea	d42311a6-1bd3-4a8e-ad30-af957e2d7828	p2p_sent	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 10:42:51.977762
ef068117-46aa-4bdb-bf2f-7dfb99141fc8	6530ba87-1ce9-452f-a161-effca88805ea	2f1e56fb-de0f-455f-a2c7-3ca91e5cdc5f	p2p_received	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 10:42:51.977762
7609c1ff-b80b-4a4d-877f-c6c9b93b3b30	2cd50e76-505c-46ca-9266-86930da7b514	917e6a59-f0ec-4f45-8746-e6bda86f205b	p2p_sent	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 10:56:01.615787
350b7555-0df0-4cb6-bc75-392f85732805	6530ba87-1ce9-452f-a161-effca88805ea	2f1e56fb-de0f-455f-a2c7-3ca91e5cdc5f	p2p_received	100.00	Test Amount	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 10:56:01.615787
7b02115a-7ce6-4a6d-bc43-c520b8053e60	2cd50e76-505c-46ca-9266-86930da7b514	917e6a59-f0ec-4f45-8746-e6bda86f205b	p2p_sent	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 10:59:05.21603
a3142e9b-d22f-427d-a48c-99168fb0c934	6530ba87-1ce9-452f-a161-effca88805ea	2f1e56fb-de0f-455f-a2c7-3ca91e5cdc5f	p2p_received	100.00	Test Amount	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 10:59:05.21603
063fd31c-8974-4b3a-9f76-54d02dddc69c	2cd50e76-505c-46ca-9266-86930da7b514	917e6a59-f0ec-4f45-8746-e6bda86f205b	p2p_sent	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 11:01:39.854922
3c43876a-362f-46c8-badd-6df9462dd2bd	6530ba87-1ce9-452f-a161-effca88805ea	2f1e56fb-de0f-455f-a2c7-3ca91e5cdc5f	p2p_received	100.00	Test Amount	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 11:01:39.854922
17f1e2f3-a9ea-4222-9105-6899c5dcd4b2	2cd50e76-505c-46ca-9266-86930da7b514	917e6a59-f0ec-4f45-8746-e6bda86f205b	p2p_sent	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 11:01:56.091659
09cc86c9-1409-429b-b48b-eaf480e92df7	6530ba87-1ce9-452f-a161-effca88805ea	2f1e56fb-de0f-455f-a2c7-3ca91e5cdc5f	p2p_received	100.00	Test Amount	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 11:01:56.091659
d256bac9-20f1-479d-9a16-21c26b95887e	2cd50e76-505c-46ca-9266-86930da7b514	917e6a59-f0ec-4f45-8746-e6bda86f205b	p2p_sent	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 11:03:17.393889
8e0c7aa1-4691-4364-8443-b7431f758b2f	6530ba87-1ce9-452f-a161-effca88805ea	2f1e56fb-de0f-455f-a2c7-3ca91e5cdc5f	p2p_received	100.00	Test Amount	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 11:03:17.393889
2cc4133c-2f51-4864-a1a3-76c1375374b9	2cd50e76-505c-46ca-9266-86930da7b514	917e6a59-f0ec-4f45-8746-e6bda86f205b	p2p_sent	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 11:06:51.328286
ac51a225-49da-4709-ba72-6826679203be	6530ba87-1ce9-452f-a161-effca88805ea	d42311a6-1bd3-4a8e-ad30-af957e2d7828	p2p_received	100.00	Test Amount	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 11:06:51.328286
d25f8c32-7f55-46ea-8d86-8a73893f08a2	6530ba87-1ce9-452f-a161-effca88805ea	d42311a6-1bd3-4a8e-ad30-af957e2d7828	p2p_sent	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 11:08:24.804637
1be561d0-c6e7-4f01-a548-5f934ae30e3b	6530ba87-1ce9-452f-a161-effca88805ea	d42311a6-1bd3-4a8e-ad30-af957e2d7828	p2p_received	100.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 11:08:24.804637
0e01ad48-5820-4267-b4b4-addef8c01091	2cd50e76-505c-46ca-9266-86930da7b514	917e6a59-f0ec-4f45-8746-e6bda86f205b	p2p_sent	300.00	Test Amount	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 11:36:04.334004
eb2620f2-232b-4621-953f-078f33c77b00	6530ba87-1ce9-452f-a161-effca88805ea	d42311a6-1bd3-4a8e-ad30-af957e2d7828	p2p_received	300.00	Test Amount	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 11:36:04.334004
4b5c1ac6-a98e-405e-9d49-a4f9a3daa01e	2cd50e76-505c-46ca-9266-86930da7b514	121a32dc-a76b-492a-a894-9e84b4e13e1f	p2p_sent	250.00	Maxim Internal	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 13:10:50.327038
20af89c6-784e-4ee5-ba4a-5f3a6de2c2d1	6530ba87-1ce9-452f-a161-effca88805ea	d42311a6-1bd3-4a8e-ad30-af957e2d7828	p2p_received	250.00	Maxim Internal	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 13:10:50.327038
1c17c60f-194d-4c97-9bd3-257251b718ea	2cd50e76-505c-46ca-9266-86930da7b514	917e6a59-f0ec-4f45-8746-e6bda86f205b	p2p_sent	500.00	Maxim Internal	\N	6530ba87-1ce9-452f-a161-effca88805ea	2025-12-27 13:17:02.157458
59ee07f4-06ae-45b7-bb95-5a77f14fbb91	6530ba87-1ce9-452f-a161-effca88805ea	d42311a6-1bd3-4a8e-ad30-af957e2d7828	p2p_received	500.00	Maxim Internal	\N	2cd50e76-505c-46ca-9266-86930da7b514	2025-12-27 13:17:02.157458
\.


--
-- Data for Name: user_rewards; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_rewards (user_id, current_xp, tier, bnpl_limit) FROM stdin;
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.users (id, keycloak_id, email, phone_number, dob, national_id_hash, is_verified, is_kyc_verified, referral_code, referred_by_id, created_at, updated_at) FROM stdin;
44598ecf-389c-4d52-9568-70a461379eb9	test-user-999	test@example.com	1234567890	1995-05-15	\N	f	f	UURDTN7Z	\N	2025-12-26 17:23:53.071828+02	2025-12-26 17:23:53.071828+02
6530ba87-1ce9-452f-a161-effca88805ea	3dabced7-2bff-46fc-9290-396687be2728	samaahmedali7@gmail.com	01225880980	1996-08-08	\N	f	f	AY-W-ZYV	\N	2025-12-26 23:05:13.792404+02	2025-12-26 23:05:13.792404+02
2cd50e76-505c-46ca-9266-86930da7b514	9a4829b2-c760-4f8d-9d4a-bac29d6cd9d5	samaahmedali999@gmail.com	01028987750	1995-09-09	\N	f	f	ZFPXDJK5	\N	2025-12-27 04:54:16.216723+02	2025-12-27 04:54:16.216723+02
\.


--
-- Name: quiz_questions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.quiz_questions_id_seq', 1, false);


--
-- Name: quizzes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.quizzes_id_seq', 1, false);


--
-- Name: cards cards_card_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cards
    ADD CONSTRAINT cards_card_number_key UNIQUE (card_number);


--
-- Name: cards cards_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cards
    ADD CONSTRAINT cards_pkey PRIMARY KEY (id);


--
-- Name: contacts contacts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.contacts
    ADD CONSTRAINT contacts_pkey PRIMARY KEY (user_id, contact_id);


--
-- Name: group_payment_members group_payment_members_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.group_payment_members
    ADD CONSTRAINT group_payment_members_pkey PRIMARY KEY (group_id, member_id);


--
-- Name: group_payments group_payments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.group_payments
    ADD CONSTRAINT group_payments_pkey PRIMARY KEY (id);


--
-- Name: otp_codes otp_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.otp_codes
    ADD CONSTRAINT otp_codes_pkey PRIMARY KEY (email);


--
-- Name: quiz_questions quiz_questions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.quiz_questions
    ADD CONSTRAINT quiz_questions_pkey PRIMARY KEY (id);


--
-- Name: quizzes quizzes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.quizzes
    ADD CONSTRAINT quizzes_pkey PRIMARY KEY (id);


--
-- Name: transactions transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT transactions_pkey PRIMARY KEY (id);


--
-- Name: user_rewards user_rewards_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_rewards
    ADD CONSTRAINT user_rewards_pkey PRIMARY KEY (user_id);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_keycloak_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_keycloak_id_key UNIQUE (keycloak_id);


--
-- Name: users users_phone_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_phone_number_key UNIQUE (phone_number);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: users users_referral_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_referral_code_key UNIQUE (referral_code);


--
-- Name: idx_referred_by; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_referred_by ON public.users USING btree (referred_by_id);


--
-- Name: group_payment_members group_payment_members_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.group_payment_members
    ADD CONSTRAINT group_payment_members_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.group_payments(id);


--
-- Name: quiz_questions quiz_questions_quiz_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.quiz_questions
    ADD CONSTRAINT quiz_questions_quiz_id_fkey FOREIGN KEY (quiz_id) REFERENCES public.quizzes(id) ON DELETE CASCADE;


--
-- Name: transactions transactions_card_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT transactions_card_id_fkey FOREIGN KEY (card_id) REFERENCES public.cards(id);


--
-- Name: users users_referred_by_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_referred_by_id_fkey FOREIGN KEY (referred_by_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- PostgreSQL database dump complete
--

\unrestrict 8AOcrUZdd1TXdN2KELrH5HNwV4GzeGNNrST3C4unOG4Awf4yRhOU2lrvKCTzAce

