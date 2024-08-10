window.addEventListener('DOMContentLoaded', function () {
    const token = localStorage.getItem("token");
    const cartProductId = localStorage.getItem("cartProductId");

    const form = document.querySelector('form');
    if (!form) {
        console.error('Form not found');
        return;
    }
    const productIdInput = form.querySelector("input[name='productId']");
    if (productIdInput) {
        productIdInput.value = cartProductId;
    } else {
        console.error('Review ID input not found');
    }

    form.onsubmit = function (e) {
        e.preventDefault();
        const quantityInput = form.querySelector("input[name='quantity']").value;
        if (!quantityInput) {
            console.error('Quantity input field is empty');
            return;
        }

        fetch('/carts/create', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                Authorization: `Bearer ${token}`
            },
            body: JSON.stringify({
                product_id: cartProductId,
                quantity: quantityInput
            }),
        })
        .then(function(response){
            if(response.ok){
                alert(`Added to cart`);
                window.location.href = '/cart/retrieve/all/';
            } else {
                response.json().then(function(data){
                    alert(`Error updating review - ${data.error}`);
                })
            }
        })
        .catch(function (error) {
            alert(`Error updating review`);
        });
    };
});