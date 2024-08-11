window.addEventListener('DOMContentLoaded', function () {
    const token = localStorage.getItem("token");
    const form = document.querySelector("form");

    fetchRecommendation();
    // Fetch recommendations with optional product type parameter
    function fetchRecommendation(queryParams = "") {
        console.log(`Fetching recommendations with query params: ${queryParams}`);
        fetch(`/products/recommendation?${queryParams}`, {
            headers: {
                Authorization: `Bearer ${token}`
            },
            method: 'GET'
        })
            .then(response => response.json())
            .then(body => {
                if (body.error) {
                    throw new Error(body.error);
                }

                const products = body.products;
                const tbody = document.querySelector("#product-tbody");
                tbody.innerHTML = ''; // Clear existing rows

                if (products.length === 0) {
                    displayErrorMessage('No products found for the selected type.');
                    return;
                }

                // Populate product table
                products.forEach(product => {
                    const row = document.createElement("tr");
                    row.classList.add("product");
                    const nameCell = document.createElement("td");
                    const descriptionCell = document.createElement("td");
                    const unitPriceCell = document.createElement("td");
                    const countryCell = document.createElement("td");
                    const productTypeCell = document.createElement("td");
                    const imageUrlCell = document.createElement("td");
                    const manufacturedOnCell = document.createElement("td");
                    const ratingCell = document.createElement("td");
                    const addFavouriteCell = document.createElement("td");
                    const addToCartCell = document.createElement("td");

                    nameCell.textContent = product.name;
                    descriptionCell.textContent = product.description;
                    unitPriceCell.textContent = product.unitPrice;
                    countryCell.textContent = product.country;
                    productTypeCell.textContent = product.productType;
                    imageUrlCell.innerHTML = `<img src="${product.imageUrl}" alt="Product Image">`;
                    manufacturedOnCell.textContent = new Date(product.manufacturedOn).toLocaleString();
                    ratingCell.textContent = product.averageRating;

                    const addFavouriteButton = document.createElement("button");
                    addFavouriteButton.textContent = "Add To Favourite";
                    addFavouriteButton.addEventListener('click', function () {
                        addToFavorites(product.id);
                    });
                    addFavouriteCell.appendChild(addFavouriteButton);

                    const addToCartButton = document.createElement("button");
                    addToCartButton.textContent = "Add to Cart";
                    addToCartButton.addEventListener('click', function () {
                        localStorage.setItem("cartProductId", product.id);
                        window.location.href = `/cart/create`;
                    });
                    addToCartCell.appendChild(addToCartButton);

                    row.appendChild(nameCell);
                    row.appendChild(descriptionCell);
                    row.appendChild(unitPriceCell);
                    row.appendChild(countryCell);
                    row.appendChild(productTypeCell);
                    row.appendChild(imageUrlCell);
                    row.appendChild(manufacturedOnCell);
                    row.appendChild(ratingCell);
                    row.appendChild(addFavouriteCell);
                    row.appendChild(addToCartCell);
                    tbody.appendChild(row);
                });

                // Clear any previous error messages
                clearErrorMessage();
            })
            .catch(error => {
                console.error(error);
                displayErrorMessage(error.message || 'An unexpected error occurred.');
            });
    }

    function handleForm(event) {
        event.preventDefault();

        // Capture the selected value from the productType dropdown
        const prodType = form.elements.productType.value;

        // Build the query parameters
        const queryParams = new URLSearchParams({ prodType }).toString();

        // Fetch recommendations with the query parameters
        fetchRecommendation(queryParams);
    }

    function addProductTypeFieldset() {
        const fieldset = document.createElement('fieldset');
        const productTypeParagraph = document.createElement('p');
        const productTypeLabel = document.createElement('label');
        productTypeLabel.textContent = 'Product Type';
        const productTypeSelect = document.createElement('select');
        productTypeSelect.id = 'productType';
        productTypeSelect.name = 'productType';

        // Placeholder option
        const placeholderOption = document.createElement('option');
        placeholderOption.value = '';
        placeholderOption.textContent = 'Select Product Type';
        productTypeSelect.appendChild(placeholderOption);

        // Append the product type elements to the fieldset
        productTypeParagraph.appendChild(productTypeLabel);
        productTypeParagraph.appendChild(productTypeSelect);
        fieldset.appendChild(productTypeParagraph);

        // Append the fieldset to the form
        form.appendChild(fieldset);

        // Populate the product type dropdown with options (this can be done if product types are known or fetched from server)
        fetch('/products', {
            headers: {
                Authorization: `Bearer ${token}`
            }
        })
        .then(response => response.json())
        .then(data => {
            if (data.error) {
                throw new Error(data.error);
            }

            const products = data.products;
            const uniqueProductTypes = new Set();

            // Extract unique product types
            products.forEach(product => {
                uniqueProductTypes.add(product.productType.toLowerCase().replace(/\s+/g, '-')); // Converts "Home Goods" to "home-goods"
            });

            // Populate the select element with unique product types
            uniqueProductTypes.forEach(type => {
                const option = document.createElement('option');
                option.value = type;
                option.textContent = type.replace(/-/g, ' '); // Converts "home-goods" back to "Home Goods"
                productTypeSelect.appendChild(option);
            });

            // Clear any previous error messages
            clearErrorMessage();
        })
        .catch(error => {
            console.error('Error fetching product types:', error);
            displayErrorMessage('Failed to load product types.');
        });
    }

    function displayErrorMessage(message) {
        let errorContainer = document.querySelector("#error-message");
        if (!errorContainer) {
            // Create error message container if it does not exist
            errorContainer = document.createElement('div');
            errorContainer.id = 'error-message';
            errorContainer.style.color = 'red';
            errorContainer.style.padding = '10px';
            errorContainer.style.border = '1px solid red';
            errorContainer.style.marginBottom = '10px';
            document.body.insertBefore(errorContainer, document.body.firstChild);
        }
        errorContainer.textContent = message;
    }

    function clearErrorMessage() {
        const errorContainer = document.querySelector("#error-message");
        if (errorContainer) {
            errorContainer.textContent = '';
        }
    }

    form.addEventListener("submit", handleForm);

    // Add the fieldset on page load
    addProductTypeFieldset();
});
