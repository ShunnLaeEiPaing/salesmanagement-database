# Ecommerce Web Application

## Setup

To get started with the eccommerce web application, follow these steps:
1. Clone this repository
https://github.com/soc-DBS/dbs-assignment-ShunnLaeEiPaing

2. Create a .env file with the following content

    ```
    DB_USER=
    DB_PASSWORD=
    DB_HOST=
    DB_DATABASE=
    DB_CONNECTION_LIMIT=1
    PORT=3000
    ```

3. Update the .env content with your database credentials accordingly.

4. Install dependencies by running `npm install`

5. Start the app by running `npm start`. Alternatively to use hot reload, start the app by running `npm run dev`.

6. You should see `App listening on port 3000`

8. Access the application in browser at http://localhost:3000

## Instructions

Open the page, `http://localhost:3000`, replace the port number accordingly if you app is not listening to port 3000

## Description 

This application allows registered members to purchase products, add the products to favourite list and leave reviews for their received products and manage their reviews. The admin user can differently view the life time value, spending amount according to age group and the most popular products that are currently add to favourite list the most.

# ServerSide #
## Entities ##

The main entities are ass follows:

- member : A registered user of application
- member_role : assigned role of each member, which can either be an admin or a customer.
- product : the items available in the app
- sale_order : an order placed by a member, which includes the product items they have purchased. The status of the order are 'COMPLETED', 'CANCELLED' or 'PACKING'.
-sale_order_item : the detailed information about each item with a sale order.

## Additional Entities
- review : The reviews of the products that the customer had purchased and the oreder is completed.
- favourite : the list of products that are the customers favourite.

## Stored procedures and user-defined funcitons

**Stored Procedures**

- **create_review(member_id,product_id,rating,review_text,review_date)** for creating reviews according to the member's id and their reveived orders.
- **delete_review(review_id,member_id)** for deleting their own review of the single member
- **update_review(member_id,review_id,rating,text,date)** for updating the rating and text of the specific review of the single member
- **calculate_clv()** to calculate the lifetime of the customer which is only accessiable to the admin.
- **addtofavourite(member_id,product_id)** to add the product into the favourite list.
- **deletefav(fav_id,member_id)** to remove the product from the favourite list 
-- **updatefav(fav_id,member_id,remark)** to leave a remark for the favourite product.
-- **generate_referral_code()** to generate the referral code when the user log in.


**User-defined Function**
- **get_all_reviews(member_id)** to get all reviews of a specific member
- **get_review(member_id,product_id)** to get a review that the member leaves for the specific product.
- **get_age_group_spending(member_id,gender,min_spending,min_member_spending)** to get the spending amount according to age group.Only the admin can only access to this feature and the parameters gender,min_spending,min_member_spending are all optionals.
- **get_all_favourite(member_id)** to retrieve all the favourite items of a member
- **get_favourite(member_id,product_id)** to retrieve an item from the favourite list of the member
- **most_favourite_count(member_id)** to get the items that are currently added to the favourite list the most which only the admin can access.
- **compute_running_total_spending()** to calculate the total spending of members who are currently active based on their completed orders.
- **place_orders()** to handle the order according to the stock quantity by the usage of this stored procedure with transaction.
-- **apply_referral_code()** to apply referral code of another user when logging in.
These stored procedures and user-defined functions include relevant error handling, such as 'only the admin can access' feature and checking the member id and flagging an error if a member attempts to add a review for a product which they have no completed order and the member can  leaves the review of the product only once.

## Implementation

To complete the end-to-end CURD funcitonality, 

- Model Funcitons : Implement funcitons to interact with the database for CURD operations related to reviews and favourites.

**Prisma ORM Usage for Cart Management**
This module handles cart operations using Prisma ORM. 

Functions
-createSingleItem(memberId, productId, quantity)
Adds a single item to the cart if it does not already exist.

-createMultipleCartItems(memberId, products)
Adds multiple items to the cart, ensuring no duplicates.

-updateSingleCartItem(memberId, cartId, productId, quantity)
Updates the quantity of a single cart item.

-updateMultipleCartItems(cartItems)
Updates quantities for multiple cart items after verifying their existence.

-deleteSingleCartItem(memberId, cartId, productId)
Removes a specific item from the cart.

-deleteMultipleCartItems(cartItems)
Deletes multiple items from the cart after confirming their presence.

-getAllCartItems(memberId)
Retrieves all cart items for a member with product details and total price calculation.

-getCartSummary(memberId)
Provides a summary of the cart: total quantity, distinct product count, and total checkout price.

-checkOutCart(cartItemsIds, memberId)
Initiates checkout by calling a stored procedure to place orders.

--productRecommendation(productType)
provide the recommendation of the provides according to their average rating.

-filterItems(filterOptions)
retrieve all the sale order products according to the filtered options.

Error Handling
Unique Constraints: Managed using Prisma's P2002 error code.
Not Found Errors: Handled with Prisma's P2025 error code.
This implementation ensures efficient cart management with robust error handling and comprehensive operations.

- Controller Functions: Implement funcitons to handle the logic and validations for hte operations.
- Routes: Define the routes for each operation and map them to corresponding controller functions.
- the routes that I implemented in this applications are
**customer side**
- post('/reviews/create') For creating new review
- get('/reviews/retrieve/all') For retrieving all review
- put('/reviews/update/:review_id') For updaing the review
- delete('/reviews/delete/:review_id') For deleting the review

- post('/favourite/create') to add the product into favourite list
- put('/favourite/update/:id') to update the remark of the favourite product
- delete('/favourite/delete/:id') to delete the favourtie product
- get('/favourite/retrieve') to get the specific product
- get('/favourite/get/:id') to get all the favourite product

- post('/create'); to add the items to the cart
- put('/update/:id'); to update the single cart item
- delete('/delete/:id'); to delete the single cart item
- get(''); to get all the cart item 
- get('/cartSummary'); to get the calculated cart summary
- put('/multipleUpdate'); to update the multiple cart item
router.delete('/multipleDelete'); to delete the multiple cart item
router.post('/checkout'); to check out the items from the cart

In this customer side, it was made sure that the customer is logged in by using router.use(jwtMiddleware.verifyToken) function.

**Admin Side**
- get('/members/generateClv') to generate the customer lifetime value and display on the webpage
- get('/dashboard/ageGroupSpending') to get the spending amount according to the age group
- get('/favourite/mostfav') to get the product that is added to favourite the most
- post('/filter') to get the filtered sale order items according to the filter options

In this admin that it was made sure that the member is admin by applying the middleware verifyIsAdmin and verify the token by applying the verifyToken middleware.


# client-side #
## Use Interface 

### Instruction

- after running npm run dev at terminal, open the browser and direct to the localhost and will see the login page
- You can see the username and password according to the instructions given below in the webpage.
- You can also use the referral code of the other users to gain the credit units for both sides.
- If you login as the customer, you can see the 'Product, Review, Favourite , Cart and Logout' Navigations.
- In the cart Option, the Bulk Update and Bulk Delete buttons are to update and delete multiple cart items.
- In the product page, as the new feature, you can see the best rating products as the recommended products
- As another new feature, you can gain the credits when somwone use your referral code and the credits are useful for discounts. The total price after applying discounts are showed inside the cart page.
- You can click one, you will be navigated to the respective page.
- If you login as the admin, you can see the dashboard, sale order, supplier and log out as navigations.
- In the dashboard, each pages to get age_group_spending, retrieve customer lifetime value and most favourite items lists are connected with the links. And you can click each of them to navigate to the respective page.

## For optional Part

- I implemented the favourite list that include 'add to favourite button' in the product page, retrieving favourite items, update the remark of the product after adding to favourite list and deleting the favourite products from the list. And retrieving all the most favourite items in the admin side.

## Conclusion
- By following the step by step instructions I provided above, you can start exploring the features and functionalities of the applications.