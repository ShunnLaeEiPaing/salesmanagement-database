window.addEventListener('DOMContentLoaded', function () {
    const token = localStorage.getItem('token');
    const reviewId = parseInt(localStorage.getItem('reviewId'));

    const form = document.querySelector('form'); // Only have 1 form in this HTML
    if (!form) {
        console.error('Form not found');
        return;
    }

    const reviewIdInput = form.querySelector('input[name=reviewId]');
    if (reviewIdInput) {
        reviewIdInput.value = reviewId;
    } else {
        console.error('Review ID input not found');
    }

    form.onsubmit = function (e) {
        e.preventDefault(); // prevent using the default submit behavior

        const ratingInput = form.querySelector('select[name=rating]');
        const reviewTextInput = form.querySelector('textarea[name=reviewText]');

        if (!ratingInput) {
            console.error('Rating not found');
            return;
        }else if (!reviewTextInput){
            console.error('review text not found');
        }

        const rating = ratingInput.value;
        const reviewText = reviewTextInput.value;

        // update review details by reviewId using fetch API with method PUT
        fetch(`/reviews/update/${reviewId}`, {
            method: "PUT",
            headers: {
                Authorization: `Bearer ${token}`,
                "Content-Type": "application/json",
            },
            body: JSON.stringify({
                rating: rating,
                reviewText: reviewText
            }),
        })
            .then(function (response) {
                if (response.ok) {
                    alert(`Review updated!`);
                    // Clear the input field
                    ratingInput.value = "";
                    reviewTextInput.value = "";
                    window.location.href = '/review/retrieve/all/';
                } else {
                    // If fail, show the error message
                    response.json().then(function (data) {
                        alert(`Error updating review - ${data.error}`);
                    });
                }
            })
            .catch(function (error) {
                alert(`Error updating review`);
            });
    };
});
